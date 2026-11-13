%option noyywrap
%option yylineno
%option noinput nounput

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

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

void printToken(char *type)
{
    printf("Line %d: %s -> %s\n", yylineno, type, yytext);
    fprintf(tokens, "Line %d: %s -> %s\n", yylineno, type, yytext);
}

void printTokenWith(char *type, char *extra)
{
    printf("Line %d: %s -> %s   [%s]\n", yylineno, type, yytext, extra);
    fprintf(tokens, "Line %d: %s -> %s   [%s]\n", yylineno, type, yytext, extra);
}

void printError(char *msg)
{
    errorcount++;
    if (yytext[0] == '"' || yytext[0] == '\'') {
        printf("Line %d: ERROR -> %s %s\n", yylineno, msg, yytext);
        fprintf(errors, "Line %d: ERROR -> %s %s\n", yylineno, msg, yytext);
    } else {
        printf("Line %d: ERROR -> %s \"%s\"\n", yylineno, msg, yytext);
        fprintf(errors, "Line %d: ERROR -> %s \"%s\"\n", yylineno, msg, yytext);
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

"int"           { keywords++; printToken("KEYWORD"); }
"bool"          { keywords++; printToken("KEYWORD"); }
"string"        { keywords++; printToken("KEYWORD"); }
"char"          { keywords++; printToken("KEYWORD"); }
"if"            { keywords++; printToken("KEYWORD"); }
"else"          { keywords++; printToken("KEYWORD"); }
"while"         { keywords++; printToken("KEYWORD"); }
"return"        { keywords++; printToken("KEYWORD"); }
"baap"          { keywords++; printToken("KEYWORD"); }
"mogambo"       { keywords++; printToken("KEYWORD"); }
"palat"         { keywords++; printToken("KEYWORD"); }
"kitneAadmiThe" { keywords++; printToken("KEYWORD"); }
"shammasBhai$"  { keywords++; printToken("KEYWORD"); }
"munirCommit@"  { keywords++; printToken("KEYWORD"); }
"bolo640"       { keywords++; printToken("KEYWORD"); }
"khatam23#"     { keywords++; printToken("KEYWORD"); }

"allIsWell$"    { boolconst++; printTokenWith("BOOLEAN", "Value=true"); }
"namumkin$"     { boolconst++; printTokenWith("BOOLEAN", "Value=false"); }
"GABBAR50@"     { boolconst++; printTokenWith("CONSTANT", "Value=50"); }
"DOAADMI2#"     { boolconst++; printTokenWith("CONSTANT", "Value=2"); }

{id}    {
            char extra[50];
            identifiers++;
            sprintf(extra, "Length=%d", yyleng);
            printTokenWith("IDENTIFIER", extra);
        }

{badid} { printError("Invalid Identifier"); }

{binary} {
            char extra[50];
            numbers++;
            sprintf(extra, "Value=%ld", strtol(yytext + 2, NULL, 2));
            printTokenWith("BINARY", extra);
        }

{digit}+ {
            char extra[50];
            numbers++;
            sprintf(extra, "Value=%s", yytext);
            printTokenWith("INTEGER", extra);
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
        }

{badchr} { printError("Invalid Character Literal"); }

"->>"   { operators++; printToken("OPERATOR"); }
"<$>"   { operators++; printToken("OPERATOR"); }
":="    { operators++; printToken("OPERATOR"); }
"<="    { operators++; printToken("OPERATOR"); }
"+"     { operators++; printToken("OPERATOR"); }

{opchar}+ {
            if (strcmp(yytext, "-") == 0 || strcmp(yytext, "->") == 0 ||
                strcmp(yytext, "<") == 0 || strcmp(yytext, "<$") == 0 ||
                strcmp(yytext, ":") == 0)
                printError("Incomplete Operator");
            else
                printError("Invalid Operator");
        }

";"     { punctuations++; printToken("PUNCTUATION"); }
","     { punctuations++; printToken("PUNCTUATION"); }
"("     { punctuations++; printToken("PUNCTUATION"); }
")"     { punctuations++; printToken("PUNCTUATION"); }
"{"     { punctuations++; printToken("PUNCTUATION"); }
"}"     { punctuations++; printToken("PUNCTUATION"); }

[ \t\r]+    { }
\n          { }
.           { printError("Unknown Symbol"); }

%%

int main(int argc, char *argv[])
{
    char folder[200] = ".";
    char path[300];

    if (argc < 2) {
        printf("Usage: scanner.exe <input file> [output folder]\n");
        return 1;
    }

    yyin = fopen(argv[1], "r");
    if (yyin == NULL) {
        printf("Cannot open file %s\n", argv[1]);
        return 1;
    }

    if (argc > 2)
        strcpy(folder, argv[2]);

    sprintf(path, "%s/tokens.txt", folder);
    tokens = fopen(path, "w");
    sprintf(path, "%s/errors.txt", folder);
    errors = fopen(path, "w");
    sprintf(path, "%s/summary.txt", folder);
    summary = fopen(path, "w");

    if (tokens == NULL || errors == NULL || summary == NULL) {
        printf("Cannot create output files in folder %s\n", folder);
        return 1;
    }

    yylex();

    printSummary(stdout);
    printSummary(summary);

    fclose(yyin);
    fclose(tokens);
    fclose(errors);
    fclose(summary);
    return 0;
}
