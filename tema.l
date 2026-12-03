%{
/* MOISE IOAN-VLAD 331CC */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

/* Definitii */
#define TYPE_NONE 0
#define TYPE_DICT 1
#define TYPE_LIST 2

/* Vector de stare pentru indentare */
int active_type[100] = {0}; /* memoria structurii */
int current_indent = 0; /* cate grupuri de 4 spatii sunt la inceput de rand */
int extra_indent_level = 0; 
int inline_depth = 0;

/* Functie auxiliara doar pentru afisare punctelor*/
void print_indent_dots(int logical_indent, int extra) {
    int count = logical_indent + 1 + extra;
    for (int i = 0; i < count; i++) {
        printf(". ");
    }
}

/* Functie care curata memoria pentru nivelurile mai adanci */
void reset_deeper_levels(int level) {
    for (int i = level + 1; i < 100; i++) {
        active_type[i] = TYPE_NONE;
    }
}
%}

%option stack
%option noyywrap
%option yylineno
%option 8bit

/* Definitii Regex */
NUMBER      [-+]?[0-9]*\.?[0-9]+
QSTRING     \'[^\']*\'
/* Sir pentru: caractere permise, excluzand separatorii si caracterele speciale */
STRING      [^: #\n\[\]\{\}]+([ \t]+[^: #\n\[\]\{\}]+)*

/* Stari exclusive */
%x DOCUMENT
%x EXPECT_VAL
/* Obiect detectat intre paranteze */
%x INLINE_OBJ
/* Dupa term rand, robotul "manaca" restul randului (newline) */
%x FINISH_LINE
/* Stari specif facute pt transf lui map in dict prin flex*/
%x KEY_PRINT_BLOCK
%x KEY_PRINT_INLINE

%%

    /* START DOCUMENT */
<INITIAL,DOCUMENT>^---.*(\n)? {
    for(int i=0; i<100; i++) active_type[i] = TYPE_NONE;
    current_indent = 0;
    inline_depth = 0;
    printf("document:\n");
    active_type[0] = TYPE_NONE; 
    BEGIN(DOCUMENT);
}

    /* REGULI DE STRUCTURA */

    /* 1. Element de lista (Dash) */
<DOCUMENT>^[ \t]*\- {
    int spaces = 0;
    while(yytext[spaces] == ' ') spaces++;
    current_indent = spaces / 4;
    
    reset_deeper_levels(current_indent);
    
    if (active_type[current_indent] != TYPE_LIST) {
        print_indent_dots(current_indent - 1, 0); 
        printf("list value:\n");
        active_type[current_indent] = TYPE_LIST;
    }
    
    BEGIN(EXPECT_VAL);
}

    /* 2. Cheie de dictionar (Key:) */
<DOCUMENT>^[ \t]*[^: #\n]+\: {
    int spaces = 0;
    while(yytext[spaces] == ' ') spaces++;
    current_indent = spaces / 4;
    
    reset_deeper_levels(current_indent);
    
    if (active_type[current_indent] != TYPE_DICT) {
        print_indent_dots(current_indent - 1, 0);
        printf("dict value:\n");
        active_type[current_indent] = TYPE_DICT;
    }
    
    print_indent_dots(current_indent, 0);
    printf("key: [");
    
    /* Returnez cheia (fara indentare) in input pentru procesare Flex */
    yyless(spaces); /* da inapoi textul cheii, fara spatii, ca sa l recitesc */
    BEGIN(KEY_PRINT_BLOCK);
}

    /* Gestiune comentarii si linii goale in document */
    /* Aceste reguli consuma explicit newline-ul pentru a evita randurile goale in output */
<DOCUMENT>^[ \t]*\n      { /* Ignora linie goala */ }
<DOCUMENT>^[ \t]*#.*\n?  { /* Ignora linie comentariu */ }

    /* Printare chei bloc (map -> dict) PENTRU IDENTARE*/
<KEY_PRINT_BLOCK>{
    "map" { printf("dict"); }
    ":"   { printf("]\n"); BEGIN(EXPECT_VAL); }
    .     { ECHO; }
}

    /* REGULI PENTRU VALORI (EXPECT_VAL) */

<EXPECT_VAL>{
    /* Caz e defapt dictionar: Dictionar in Lista (- key: val) */
    /* Excludem [ si { pentru a nu fura startul inline */
    [^: #\n\[\]\{\}]+\: {
        active_type[current_indent + 1] = TYPE_DICT;
        
        print_indent_dots(current_indent, 0);
        printf("dict value:\n");
        
        print_indent_dots(current_indent + 1, 0);
        printf("key: [");
        
        /* Reprocesam cheia pentru inlocuire map->dict */
        yyless(0);
        BEGIN(KEY_PRINT_BLOCK);
    }

    /* Valoare Numerica */
    {NUMBER} {
        int lvl = (active_type[current_indent + 1] == TYPE_DICT) ? current_indent + 1 : current_indent;
        print_indent_dots(lvl, 0);
        printf("numeric value: [%s]\n", yytext);
        BEGIN(FINISH_LINE);
    }

    /* Valoare String cu ghilimele */
    {QSTRING} {
        int lvl = (active_type[current_indent + 1] == TYPE_DICT) ? current_indent + 1 : current_indent;
        print_indent_dots(lvl, 0);
        /* printez string incep cu al doilea caracter,dar cu lung totala minus 2(scap de ghilimele) */
        printf("string value: [%.*s]\n", yyleng - 2, yytext + 1);
        BEGIN(FINISH_LINE);
    }

    /* Start Inline List */
    \[ {
        extra_indent_level = (active_type[current_indent + 1] == TYPE_DICT) ? current_indent + 1 : current_indent;
        inline_depth = 0;
        /* returnez paranteza inapoi la buffer */
        yyless(0); 
        /* trec in starea de obiect inline si las acea stare sa se ocupe de paranteze */
        BEGIN(INLINE_OBJ);
    }

    /* Start Inline Dict */
    \{ {
        extra_indent_level = (active_type[current_indent + 1] == TYPE_DICT) ? current_indent + 1 : current_indent;
        inline_depth = 0;
        yyless(0);
        BEGIN(INLINE_OBJ);
    }

    /* Valoare String simpla */
    {STRING} {
        int lvl = (active_type[current_indent + 1] == TYPE_DICT) ? current_indent + 1 : current_indent;
        print_indent_dots(lvl, 0);
        printf("string value: [%s]\n", yytext);
        BEGIN(FINISH_LINE);
    }

    /* Linie goala sau comentariu la final de rand */
    /* Consum caracterul ca sa nu apara randuri goale in output si ne intoarcem la document*/
    (\n|#.*\n?) {
        BEGIN(DOCUMENT);
    }
    
    [ \t]+ { /* Ignoram spatiile */ }
}

    /* Curatare final de linie */
<FINISH_LINE>.*(\n)? {
    /* Consumam tot restul liniei (comment, newline) si revenim la document */
    BEGIN(DOCUMENT);
}

    /* se ocupa de tot ce e intre paranteze */
    /* cant se deschide paranteza, creste adancimea */
<INLINE_OBJ>\[ {
    print_indent_dots(extra_indent_level + inline_depth, 0);
    printf("list value:\n");
    inline_depth++;
}

<INLINE_OBJ>\{ {
    print_indent_dots(extra_indent_level + inline_depth, 0);
    printf("dict value:\n");
    inline_depth++;
}

    /* cand se inchide paranteza, scade adancimea, daca e 0 se intoarce in document */
<INLINE_OBJ>[\]\}][ \t]*(#.*)?(\n)? {
    inline_depth--;
    if (inline_depth == 0) BEGIN(DOCUMENT);
}

<INLINE_OBJ>{QSTRING} {
    print_indent_dots(extra_indent_level + inline_depth, 0);
    /* printez string incep cu al doilea caracter,dar cu lung totala minus 2(scap de ghilimele) */
    printf("string value: [%.*s]\n", yyleng - 2, yytext + 1);
}

<INLINE_OBJ>{NUMBER} {
    print_indent_dots(extra_indent_level + inline_depth, 0);
    printf("numeric value: [%s]\n", yytext);
}

<INLINE_OBJ>[^:,\[\]\{\} \t\n]+ {
    print_indent_dots(extra_indent_level + inline_depth, 0);
    printf("string value: [%s]\n", yytext);
}

<INLINE_OBJ>[^:,\[\]\{\} \t\n]+\: {
    print_indent_dots(extra_indent_level + inline_depth, 0);
    printf("key: [");
    yyless(0);
    BEGIN(KEY_PRINT_INLINE);
}

<INLINE_OBJ>[, \t\n]+ { }

    /* Printare chei inline (map in dict) */
<KEY_PRINT_INLINE>{
    "map" { printf("dict"); }
    ":"   { printf("]\n"); BEGIN(INLINE_OBJ); }
    .     { ECHO; }
}

    /* Catch all */
. { }

%%

int main(int argc, char *argv[]) {
    if (argc < 2) return 1;
    FILE *f = fopen(argv[1], "r");
    if (!f) return 1;
    yyin = f;
    yylex();
    fclose(f);
    return 0;
}
