%option noyywrap
%option yylineno
%option noinput nounput

%{
/* Phase 2 scanner.
   Same patterns, same order and same 16 keywords / 5 operators /
   6 punctuations as the Phase 1 scanner. The only change is that every
   valid token is now also returned to the parser (parser.y). */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "y.tab.h"

FILE *tokens;
FILE *errors;
FILE *summary;

int keywords = 0;
int identifiers = 0;
int numbers = 0;
int strings = 0;
int boolconst = 0;
int operators = 0;
int punctuations = 0;
int comments = 0;
int errorcount = 0;

/* line of the token just returned and of the one before it
   (the parser uses prev_line to report a missing ';' on the right line) */
int tok_line = 1;
int prev_line = 1;

#define TOK(t) do { prev_line = tok_line; tok_line = yylineno; \
                    yylloc.first_line = yylineno; return (t); } while (0)

void printToken(char *type)
{
    fprintf(tokens, "Line %d: %s -> %s\n", yylineno, type, yytext);
}

void printTokenWith(char *type, char *extra)
{
    fprintf(tokens, "Line %d: %s -> %s   [%s]\n", yylineno, type, yytext, extra);
}

void printError(char *msg)
{
    errorcount++;
    if (yytext[0] == '"' || yytext[0] == '\'') {
        printf("Line %d: LEXICAL ERROR -> %s %s\n", yylineno, msg, yytext);
        fprintf(errors, "Line %d: LEXICAL ERROR -> %s %s\n", yylineno, msg, yytext);
    } else {
        printf("Line %d: LEXICAL ERROR -> %s \"%s\"\n", yylineno, msg, yytext);
        fprintf(errors, "Line %d: LEXICAL ERROR -> %s \"%s\"\n", yylineno, msg, yytext);
    }
}

int stringLength()
{
    int count = 0;
    int i;
    for (i = 1; i < yyleng - 1; i++) {
        if (yytext[i] == '\\')
            i++;
        count++;
    }
    return count;
}

void printSummary(FILE *f)
{
    fprintf(f, "\n========== TOKEN SUMMARY ==========\n");
    fprintf(f, "Keywords                 : %d\n", keywords);
    fprintf(f, "Identifiers              : %d\n", identifiers);
    fprintf(f, "Numeric literals         : %d\n", numbers);
    fprintf(f, "String/character literals: %d\n", strings);
    fprintf(f, "Boolean literals/constants: %d\n", boolconst);
    fprintf(f, "Operators                : %d\n", operators);
    fprintf(f, "Punctuations             : %d\n", punctuations);
    fprintf(f, "Comments ignored         : %d\n", comments);
    fprintf(f, "Lexical errors           : %d\n", errorcount);
    fprintf(f, "===================================\n");
}
%}

digit       [0-9]
id          _s[a-zA-Z0-9]*
badid       [a-zA-Z_][a-zA-Z0-9_]*[$@#]?
binary      0b[01]+
badnum      {digit}[a-zA-Z0-9_.]*
str         \"([^"\\\n]|\\[nt"\\])*\"
badstr      \"([^"\\\n]|\\.)*\"
unterm      \"([^"\\\n]|\\.)*\\?
chr         '([^'\\\n]|\\[nt'\\0])'
badchr      '([^'\\\n]|\\.)*'?
opchar      [-+<>=:$!&|*/%^~?]

%%

"//".*      { comments++; }
"##".*      { comments++; }

"int"           { keywords++; printToken("KEYWORD"); TOK(KW_INT); }
"bool"          { keywords++; printToken("KEYWORD"); TOK(KW_BOOL); }
"string"        { keywords++; printToken("KEYWORD"); TOK(KW_STRING); }
"char"          { keywords++; printToken("KEYWORD"); TOK(KW_CHAR); }
"if"            { keywords++; printToken("KEYWORD"); TOK(KW_IF); }
"else"          { keywords++; printToken("KEYWORD"); TOK(KW_ELSE); }
"while"         { keywords++; printToken("KEYWORD"); TOK(KW_WHILE); }
"return"        { keywords++; printToken("KEYWORD"); TOK(KW_RETURN); }
"baap"          { keywords++; printToken("KEYWORD"); TOK(KW_BAAP); }
"mogambo"       { keywords++; printToken("KEYWORD"); TOK(KW_MOGAMBO); }
"palat"         { keywords++; printToken("KEYWORD"); TOK(KW_PALAT); }
"kitneAadmiThe" { keywords++; printToken("KEYWORD"); TOK(KW_KITNEAADMITHE); }
"shammasBhai$"  { keywords++; printToken("KEYWORD"); TOK(KW_SHAMMASBHAI); }
"munirCommit@"  { keywords++; printToken("KEYWORD"); TOK(KW_MUNIRCOMMIT); }
"bolo640"       { keywords++; printToken("KEYWORD"); TOK(KW_BOLO640); }
"khatam23#"     { keywords++; printToken("KEYWORD"); TOK(KW_KHATAM23); }

"allIsWell$"    { boolconst++; printTokenWith("BOOLEAN", "Value=true");
                  yylval.num = 1; TOK(BOOLEAN); }
"namumkin$"     { boolconst++; printTokenWith("BOOLEAN", "Value=false");
                  yylval.num = 0; TOK(BOOLEAN); }
"GABBAR50@"     { boolconst++; printTokenWith("CONSTANT", "Value=50");
                  yylval.num = 50; TOK(CONSTANT); }
"DOAADMI2#"     { boolconst++; printTokenWith("CONSTANT", "Value=2");
                  yylval.num = 2; TOK(CONSTANT); }

{id}    {
            char extra[50];
            identifiers++;
            sprintf(extra, "Length=%d", yyleng);
            printTokenWith("IDENTIFIER", extra);
            yylval.str = strdup(yytext);
            TOK(IDENTIFIER);
        }

{badid} { printError("Invalid Identifier"); }

{binary} {
            char extra[50];
            numbers++;
            yylval.num = (int) strtol(yytext + 2, NULL, 2);
            sprintf(extra, "Value=%d", yylval.num);
            printTokenWith("BINARY", extra);
            TOK(BINARY);
        }

{digit}+ {
            char extra[50];
            numbers++;
            sprintf(extra, "Value=%s", yytext);
            printTokenWith("INTEGER", extra);
            yylval.num = atoi(yytext);
            TOK(INTEGER);
        }

{badnum} { printError("Malformed Number"); }

{str}   {
            char extra[50];
            int len = stringLength();
            if (len < 3) {
                printError("String Too Short");
            } else {
                strings++;
                sprintf(extra, "Length=%d", len);
                printTokenWith("STRING", extra);
                yylval.str = strdup(yytext);
                TOK(STRING);
            }
        }

{badstr} { printError("Invalid Escape Sequence"); }
{unterm} { printError("Unterminated String"); }

{chr}   {
            char extra[50];
            int ascii;
            if (yytext[1] == '\\') {
                if (yytext[2] == 'n')
                    ascii = 10;
                else if (yytext[2] == 't')
                    ascii = 9;
                else if (yytext[2] == '0')
                    ascii = 0;
                else
                    ascii = yytext[2];
            } else {
                ascii = yytext[1];
            }
            strings++;
            sprintf(extra, "ASCII=%d", ascii);
            printTokenWith("CHAR", extra);
            yylval.str = strdup(yytext);
            TOK(CHAR);
        }

{badchr} { printError("Invalid Character Literal"); }

"->>"   { operators++; printToken("OPERATOR"); TOK(OP_OUTPUT); }
"<$>"   { operators++; printToken("OPERATOR"); TOK(OP_SWAP); }
":="    { operators++; printToken("OPERATOR"); TOK(OP_ASSIGN); }
"<="    { operators++; printToken("OPERATOR"); TOK(OP_LE); }
"+"     { operators++; printToken("OPERATOR"); TOK(OP_PLUS); }

{opchar}+ {
            if (strcmp(yytext, "-") == 0 || strcmp(yytext, "->") == 0 ||
                strcmp(yytext, "<") == 0 || strcmp(yytext, "<$") == 0 ||
                strcmp(yytext, ":") == 0)
                printError("Incomplete Operator");
            else
                printError("Invalid Operator");
        }

";"     { punctuations++; printToken("PUNCTUATION"); TOK(SEMICOLON); }
","     { punctuations++; printToken("PUNCTUATION"); TOK(COMMA); }
"("     { punctuations++; printToken("PUNCTUATION"); TOK(LPAREN); }
")"     { punctuations++; printToken("PUNCTUATION"); TOK(RPAREN); }
"{"     { punctuations++; printToken("PUNCTUATION"); TOK(LBRACE); }
"}"     { punctuations++; printToken("PUNCTUATION"); TOK(RBRACE); }

[ \t\r]+    { }
\n          { }
.           { printError("Unknown Symbol"); }

%%
