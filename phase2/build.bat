@echo off
rem Phase 2 build: scanner (flex) + parser (yacc/bison) + gcc
flex scanner.l
bison -dy -Wno-yacc parser.y
gcc lex.yy.c y.tab.c -o parser.exe
echo Build done. Run:  parser.exe valid_test.txt output\valid
