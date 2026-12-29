import 'dart:io';

void main() {
  print('hello, ' + (stdin.readLineSync() ?? 'world'));
}
