program hello
  implicit none
  character(len=256) :: name
  integer :: status
  read(*, '(A)', iostat=status) name
  if (status /= 0) name = 'world'
  print '(A)', 'hello, ' // trim(name)
end program
