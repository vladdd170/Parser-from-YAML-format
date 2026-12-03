CC=gcc
CFLAGS=-Wall -g
LEX=flex
LFLAGS=

tema: tema.l
	$(LEX) $(LFLAGS) tema.l
	$(CC) $(CFLAGS) -o tema lex.yy.c -lfl

clean:
	rm -f lex.yy.c tema tema.exe

test: tema
	./tema t1.yml > t1-test.out
	./tema t2.yml > t2-test.out
	./tema t3.yml > t3-test.out
	./tema tinline1.yml > tinline1-test.out
	./tema tinline2.yml > tinline2-test.out
	./tema mytest1.yml > mytest1-test.out
	./tema mytest2.yml > mytest2-test.out

.PHONY: clean test

