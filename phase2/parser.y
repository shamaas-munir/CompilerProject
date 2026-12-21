%{
/* Phase 2 - Syntax analyzer for my Bollywood language (Phase 1 tokens)
   Shammas Munir  L1F23BSCS0640 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

int yylex(void);
void yyerror(const char *msg);

extern FILE *yyin;
extern char *yytext;
extern int yylineno;
extern FILE *tokens, *errors, *summary;
extern int errorcount;          /* lexical errors (from scanner.l) */
extern int tok_line, prev_line;
void printSummary(FILE *f);

FILE *parseout;                 /* copy of everything printed on screen */
int syntaxerrors = 0;
int errline = 0;

/* print to the screen and to parse_output.txt */
void report(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    vprintf(fmt, ap);
    va_end(ap);
    va_start(ap, fmt);
    vfprintf(parseout, fmt, ap);
    va_end(ap);
}
%}

%union {
    int   num;
    char *str;
}

%locations
%define parse.error custom
%define parse.lac full

/* keywords (16) - same lexemes as Phase 1 */
%token KW_INT "int"  KW_BOOL "bool"  KW_STRING "string"  KW_CHAR "char"
%token KW_IF "if"  KW_ELSE "else"  KW_WHILE "while"  KW_RETURN "return"
%token KW_BAAP "baap"  KW_MOGAMBO "mogambo"  KW_PALAT "palat"
%token KW_KITNEAADMITHE "kitneAadmiThe"
%token KW_SHAMMASBHAI "shammasBhai$"  KW_MUNIRCOMMIT "munirCommit@"
%token KW_BOLO640 "bolo640"  KW_KHATAM23 "khatam23#"

/* identifiers and literals */
%token <str> IDENTIFIER STRING CHAR
%token <num> INTEGER BINARY BOOLEAN CONSTANT

/* operators (5) */
%token OP_PLUS "+"  OP_LE "<="  OP_ASSIGN ":="  OP_OUTPUT "->>"  OP_SWAP "<$>"

/* punctuations (6) */
%token SEMICOLON ";"  COMMA ","  LPAREN "("  RPAREN ")"  LBRACE "{"  RBRACE "}"

%%

program        : global_list main_block
               ;

global_list    : global_list global_item
               | /* empty */
               ;

global_item    : declaration
               | function_def
               | error SEMICOLON          { yyerrok; }
               ;

main_block     : main_start LBRACE stmt_list KW_KHATAM23 SEMICOLON RBRACE
                 { report("Line %d: Program end (khatam23#)\n", @4.first_line); }
               ;

main_start     : KW_SHAMMASBHAI LPAREN RPAREN
                 { report("Line %d: Program start (shammasBhai$)\n", @1.first_line); }
               ;

function_def   : KW_BAAP type IDENTIFIER LPAREN param_list_opt RPAREN block
                 { report("Line %d: Function definition (baap) -> %s\n", @1.first_line, $3); }
               ;

param_list_opt : param_list
               | /* empty */
               ;

param_list     : param_list COMMA param
               | param
               ;

param          : type IDENTIFIER
               ;

block          : LBRACE stmt_list RBRACE
               ;

stmt_list      : stmt_list stmt
               | /* empty */
               ;

stmt           : declaration
               | assign_stmt
               | swap_stmt
               | if_stmt
               | while_stmt
               | repeat_stmt
               | output_stmt
               | input_stmt
               | return_stmt
               | break_stmt
               | error SEMICOLON          { yyerrok; }
               ;

declaration    : type IDENTIFIER OP_ASSIGN expr SEMICOLON
                 { report("Line %d: Declaration statement -> %s\n", @1.first_line, $2); }
               | type IDENTIFIER SEMICOLON
                 { report("Line %d: Declaration statement -> %s\n", @1.first_line, $2); }
               | KW_MUNIRCOMMIT type IDENTIFIER OP_ASSIGN expr SEMICOLON
                 { report("Line %d: Constant declaration (munirCommit@) -> %s\n", @1.first_line, $3); }
               ;

type           : KW_INT
               | KW_BOOL
               | KW_STRING
               | KW_CHAR
               ;

assign_stmt    : IDENTIFIER OP_ASSIGN expr SEMICOLON
                 { report("Line %d: Assignment statement -> %s\n", @1.first_line, $1); }
               ;

swap_stmt      : IDENTIFIER OP_SWAP IDENTIFIER SEMICOLON
                 { report("Line %d: Swap statement -> %s <$> %s\n", @1.first_line, $1, $3); }
               ;

if_stmt        : KW_IF LPAREN expr RPAREN block
                 { report("Line %d: Conditional statement (if)\n", @1.first_line); }
               | KW_IF LPAREN expr RPAREN block KW_ELSE block
                 { report("Line %d: Conditional statement (if-else)\n", @1.first_line); }
               ;

while_stmt     : KW_WHILE LPAREN expr RPAREN block
                 { report("Line %d: Loop statement (while)\n", @1.first_line); }
               ;

repeat_stmt    : KW_KITNEAADMITHE LPAREN expr RPAREN block
                 { report("Line %d: Loop statement (kitneAadmiThe)\n", @1.first_line); }
               ;

output_stmt    : KW_MOGAMBO OP_OUTPUT expr SEMICOLON
                 { report("Line %d: Output statement (mogambo)\n", @1.first_line); }
               ;

input_stmt     : KW_BOLO640 LPAREN IDENTIFIER RPAREN SEMICOLON
                 { report("Line %d: Input statement (bolo640) -> %s\n", @1.first_line, $3); }
               ;

return_stmt    : KW_RETURN expr SEMICOLON
                 { report("Line %d: Return statement\n", @1.first_line); }
               ;

break_stmt     : KW_PALAT SEMICOLON
                 { report("Line %d: Break statement (palat)\n", @1.first_line); }
               ;

expr           : arith OP_LE arith
               | arith
               ;

arith          : arith OP_PLUS term
               | term
               ;

term           : IDENTIFIER
               | IDENTIFIER LPAREN arg_list_opt RPAREN
               | INTEGER
               | BINARY
               | STRING
               | CHAR
               | BOOLEAN
               | CONSTANT
               | LPAREN expr RPAREN
               ;

arg_list_opt   : arg_list
               | /* empty */
               ;

arg_list       : arg_list COMMA expr
               | expr
               ;

%%

/* tokens that stand for a group of lexemes (shown by name, not quoted) */
static int isCategory(yysymbol_kind_t kind)
{
    return kind == YYSYMBOL_IDENTIFIER || kind == YYSYMBOL_STRING ||
           kind == YYSYMBOL_CHAR || kind == YYSYMBOL_INTEGER ||
           kind == YYSYMBOL_BINARY || kind == YYSYMBOL_BOOLEAN ||
           kind == YYSYMBOL_CONSTANT || kind == YYSYMBOL_YYEOF;
}

/* token name for messages: mogambo -> 'mogambo', IDENTIFIER stays IDENTIFIER */
static void tokenName(yysymbol_kind_t kind, char *out)
{
    if (isCategory(kind))
        strcpy(out, yysymbol_name(kind));
    else
        sprintf(out, "'%s'", yysymbol_name(kind));
}

/* Called by Bison on a syntax error. It finds the expected tokens and the
   found token, decides the nature of the error, and passes the message
   to yyerror. */
static int yyreport_syntax_error(const yypcontext_t *ctx)
{
    yysymbol_kind_t expected[YYNTOKENS];
    yysymbol_kind_t found = yypcontext_token(ctx);
    int n = yypcontext_expected_tokens(ctx, expected, YYNTOKENS);
    char msg[600], name[60], foundtext[120];
    const char *nature;
    int i, missingSemi = 0;

    for (i = 0; i < n; i++)
        if (expected[i] == YYSYMBOL_SEMICOLON)
            missingSemi = 1;

    errline = yypcontext_location(ctx)->first_line;

    /* what was found */
    tokenName(found, name);
    if (found == YYSYMBOL_YYEOF)
        strcpy(foundtext, "end of file");
    else if (isCategory(found))
        sprintf(foundtext, "%s \"%s\"", name, yytext);
    else
        strcpy(foundtext, name);

    if (missingSemi && found != YYSYMBOL_YYEOF && tok_line > prev_line) {
        /* statement ended at the end of the previous line without ';' */
        nature = "Missing token";
        errline = prev_line;
        sprintf(msg, "(%s) -> expected ';' but found %s on line %d",
                nature, foundtext, tok_line);
    } else {
        /* one possible token = it is missing; many = the structure is wrong
           (code after khatam23# is also a structure error) */
        if (n == 1 && expected[0] != YYSYMBOL_YYEOF)
            nature = "Missing token";
        else
            nature = "Invalid statement structure";
        sprintf(msg, "(%s) -> expected ", nature);
        for (i = 0; i < n && i < 6; i++) {
            tokenName(expected[i], name);
            if (i > 0)
                strcat(msg, " or ");
            strcat(msg, name);
        }
        if (n > 6)
            strcat(msg, " or ...");
        strcat(msg, " but found ");
        strcat(msg, foundtext);
    }

    yyerror(msg);
    return 0;
}

void yyerror(const char *msg)
{
    syntaxerrors++;
    report("Line %d: SYNTAX ERROR %s\n", errline ? errline : yylineno, msg);
    fprintf(errors, "Line %d: SYNTAX ERROR %s\n", errline ? errline : yylineno, msg);
    errline = 0;
}

int main(int argc, char *argv[])
{
    char folder[200] = ".";
    char path[300];

    if (argc < 2) {
        printf("Usage: parser.exe <input file> [output folder]\n");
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
    sprintf(path, "%s/parse_output.txt", folder);
    parseout = fopen(path, "w");

    if (tokens == NULL || errors == NULL || summary == NULL || parseout == NULL) {
        printf("Cannot create output files in folder %s\n", folder);
        return 1;
    }

    report("Parsing %s\n\n", argv[1]);
    yyparse();

    report("\n");
    if (syntaxerrors == 0 && errorcount == 0) {
        report("Syntax analysis successful\n");
    } else {
        report("Syntax analysis failed: %d syntax error(s), %d lexical error(s)\n",
               syntaxerrors, errorcount);
    }

    printSummary(summary);
    fprintf(summary, "Syntax errors            : %d\n", syntaxerrors);
    fprintf(summary, "Result                   : %s\n",
            (syntaxerrors == 0 && errorcount == 0) ? "Syntax analysis successful"
                                                   : "Syntax analysis failed");

    fclose(yyin);
    fclose(tokens);
    fclose(errors);
    fclose(summary);
    fclose(parseout);
    return (syntaxerrors == 0 && errorcount == 0) ? 0 : 1;
}
