module uci_input
  use, intrinsic :: iso_c_binding, only: c_char, c_int, c_intptr_t, c_long, c_short, c_size_t
#if defined(PANDATRAN_WINDOWS)
  use, intrinsic :: iso_c_binding, only: c_associated, c_int64_t, c_null_ptr, c_ptr
#endif
  implicit none
  private

#if defined(PANDATRAN_WINDOWS)
  integer(c_int), parameter :: std_input_handle = -10, file_type_pipe = 3, enable_line_input = 2
  integer(c_int), parameter :: error_handle_eof = 38, error_broken_pipe = 109
  integer(c_short), parameter :: key_event = 1, return_key = 13
#elif defined(PANDATRAN_MACOS)
  integer, parameter :: poll_count_kind = c_int
#elif defined(PANDATRAN_LINUX)
  integer, parameter :: poll_count_kind = c_long
#else
#error "Select the UCI transport for Windows, macOS, or Linux."
#endif

  integer, parameter, public :: line_ready = 1, no_line = 0, input_closed = -1

#if defined(PANDATRAN_WINDOWS)
  ! INPUT_RECORD's union is the size of KEY_EVENT_RECORD on Win64.
  type, bind(c) :: console_event
    integer(c_short) :: event_type
    integer(c_int) :: key_down
    integer(c_short) :: repeat_count, virtual_key, scan_code, unicode_char
    integer(c_int) :: control_keys
  end type console_event
#else
  type, bind(c) :: poll_descriptor
    integer(c_int) :: fd
    integer(c_short) :: events, revents
  end type poll_descriptor
#endif

  type, public :: line_reader
#if defined(PANDATRAN_WINDOWS)
    type(c_ptr), private :: handle = c_null_ptr
    integer(c_int), private :: handle_type = 0, console_mode = 0
    logical, private :: is_console = .false.
#else
    integer(c_int) :: fd = 0
#endif
    character(kind=c_char, len=4096), private :: buffer
    character(len=:), allocatable, private :: partial
    integer, private :: first = 1, last = 0
    logical, private :: closed = .false.
  contains
    procedure :: read_line
  end type line_reader

  interface
#if defined(PANDATRAN_WINDOWS)
    function get_std_handle(which) bind(c, name='GetStdHandle') result(handle)
      import :: c_int, c_ptr
      integer(c_int), value :: which
      type(c_ptr) :: handle
    end function get_std_handle

    function get_file_type(handle) bind(c, name='GetFileType') result(kind)
      import :: c_int, c_ptr
      type(c_ptr), value :: handle
      integer(c_int) :: kind
    end function get_file_type

    function get_console_mode(handle, mode) bind(c, name='GetConsoleMode') result(ok)
      import :: c_int, c_ptr
      type(c_ptr), value :: handle
      integer(c_int), intent(out) :: mode
      integer(c_int) :: ok
    end function get_console_mode

    function get_console_event_count(handle, count) bind(c, name='GetNumberOfConsoleInputEvents') result(ok)
      import :: c_int, c_ptr
      type(c_ptr), value :: handle
      integer(c_int), intent(out) :: count
      integer(c_int) :: ok
    end function get_console_event_count

    function peek_console(handle, events, capacity, count) bind(c, name='PeekConsoleInputW') result(ok)
      import :: console_event, c_int, c_ptr
      type(c_ptr), value :: handle
      type(console_event), intent(out) :: events(*)
      integer(c_int), value :: capacity
      integer(c_int), intent(out) :: count
      integer(c_int) :: ok
    end function peek_console

    function peek_pipe(handle, buffer, capacity, bytes_read, available, remaining) &
        bind(c, name='PeekNamedPipe') result(ok)
      import :: c_int, c_ptr
      type(c_ptr), value :: handle, buffer, bytes_read, remaining
      integer(c_int), value :: capacity
      integer(c_int), intent(out) :: available
      integer(c_int) :: ok
    end function peek_pipe

    function read_file(handle, buffer, capacity, bytes_read, overlapped) bind(c, name='ReadFile') result(ok)
      import :: c_char, c_int, c_ptr
      type(c_ptr), value :: handle, overlapped
      character(kind=c_char), intent(out) :: buffer(*)
      integer(c_int), value :: capacity
      integer(c_int), intent(out) :: bytes_read
      integer(c_int) :: ok
    end function read_file

    function last_error() bind(c, name='GetLastError') result(code)
      import :: c_int
      integer(c_int) :: code
    end function last_error

    function milliseconds() bind(c, name='GetTickCount64') result(tick)
      import :: c_int64_t
      integer(c_int64_t) :: tick
    end function milliseconds

    subroutine sleep_ms(delay) bind(c, name='Sleep')
      import :: c_int
      integer(c_int), value :: delay
    end subroutine sleep_ms
#else
    function poll(descriptor, count, timeout) bind(c, name='poll') result(ready)
      import :: poll_descriptor, poll_count_kind, c_int
      type(poll_descriptor), intent(inout) :: descriptor
      integer(poll_count_kind), value :: count
      integer(c_int), value :: timeout
      integer(c_int) :: ready
    end function poll

    function read_fd(fd, buffer, count) bind(c, name='read') result(size_read)
      import :: c_char, c_int, c_intptr_t, c_size_t
      integer(c_int), value :: fd
      character(kind=c_char), intent(out) :: buffer(*)
      integer(c_size_t), value :: count
      integer(c_intptr_t) :: size_read
    end function read_fd
#endif
  end interface

contains

  subroutine read_line(reader, timeout, line, status)
    class(line_reader), intent(inout) :: reader
    integer, intent(in) :: timeout
    character(len=:), allocatable, intent(out) :: line
    integer, intent(out) :: status
#if !defined(PANDATRAN_WINDOWS)
    type(poll_descriptor) :: descriptor
#endif
    integer(c_int) :: ready
    integer(c_intptr_t) :: size_read
    integer :: newline

    if (.not. allocated(reader%partial)) reader%partial = ''
    do
      if (reader%first <= reader%last) then
        newline = index(reader%buffer(reader%first:reader%last), achar(10))
        if (newline /= 0) then
          newline = reader%first + newline - 1
          line = reader%partial // reader%buffer(reader%first:newline-1)
          reader%partial = ''
          reader%first = newline + 1
          status = line_ready
          return
        end if
        reader%partial = reader%partial // reader%buffer(reader%first:reader%last)
        reader%first = reader%last + 1
      end if

      if (reader%closed) then
        status = input_closed
        return
      end if
#if defined(PANDATRAN_WINDOWS)
      call read_windows(reader, timeout, ready, size_read)
      if (ready == 0) then
        status = no_line
        return
      end if
#else
      descriptor = poll_descriptor(reader%fd, 1_c_short, 0_c_short) ! POLLIN
      ready = poll(descriptor, int(1, poll_count_kind), int(timeout, c_int))
      if (ready == 0) then
        status = no_line
        return
      end if
      if (ready > 0) then
        size_read = read_fd(reader%fd, reader%buffer, len(reader%buffer, kind=c_size_t))
      else
        size_read = -1
      end if
#endif
      if (size_read <= 0) then
        reader%closed = .true.
        if (size_read == 0 .and. len(reader%partial) > 0) then
          call move_alloc(reader%partial, line)
          status = line_ready
          return
        end if
      end if
      reader%first = 1
      reader%last = int(size_read)
    end do
  end subroutine read_line

#if defined(PANDATRAN_WINDOWS)
  subroutine read_windows(reader, timeout, ready, size_read)
    class(line_reader), intent(inout) :: reader
    integer, intent(in) :: timeout
    integer(c_int), intent(out) :: ready
    integer(c_intptr_t), intent(out) :: size_read
    integer(c_int) :: capacity, available, bytes_read, code
    integer(c_int64_t) :: started

    ready = 1
    size_read = -1
    if (.not. c_associated(reader%handle)) then
      reader%handle = get_std_handle(std_input_handle)
      if (.not. c_associated(reader%handle)) return
      reader%handle_type = get_file_type(reader%handle)
      if (reader%handle_type == 0) return
      reader%is_console = get_console_mode(reader%handle, reader%console_mode) /= 0
    end if

    capacity = len(reader%buffer, kind=c_int)
    if (timeout >= 0 .and. (reader%is_console .or. reader%handle_type == file_type_pipe)) then
      if (timeout > 0) started = milliseconds()
      do
        if (reader%is_console) then
          available = console_ready(reader)
          if (available < 0) return
        else
          if (peek_pipe(reader%handle, c_null_ptr, 0_c_int, c_null_ptr, available, c_null_ptr) == 0) then
            code = last_error()
            if (code == error_broken_pipe .or. code == error_handle_eof) size_read = 0
            return
          end if
          if (available > 0) capacity = min(capacity, available)
        end if
        if (available > 0) exit
        if (timeout == 0) then
          ready = 0
          return
        end if
        if (milliseconds() - started >= timeout) then
          ready = 0
          return
        end if
        call sleep_ms(1_c_int)
      end do
    end if

    if (read_file(reader%handle, reader%buffer, capacity, bytes_read, c_null_ptr) /= 0) then
      size_read = bytes_read
    else
      code = last_error()
      if (code == error_broken_pipe .or. code == error_handle_eof) size_read = 0
    end if
  end subroutine read_windows

  integer(c_int) function console_ready(reader) result(ready)
    class(line_reader), intent(in) :: reader
    type(console_event), allocatable :: events(:)
    integer(c_int) :: pending, copied, i

    ready = -1
    if (get_console_event_count(reader%handle, pending) == 0) return
    if (pending == 0) then
      ready = 0
      return
    end if
    allocate(events(pending))
    if (peek_console(reader%handle, events, pending, copied) == 0) return
    do i = 1, copied
      if (events(i)%event_type /= key_event .or. events(i)%key_down == 0) cycle
      if (iand(reader%console_mode, enable_line_input) /= 0) then
        ! A cooked console read blocks until Enter, even when keys are queued.
        if (events(i)%virtual_key /= return_key) cycle
      else
        if (events(i)%unicode_char == 0) cycle
      end if
      ready = 1
      return
    end do
    ready = 0
  end function console_ready
#endif

end module uci_input
