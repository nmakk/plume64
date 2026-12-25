/* Plume : traitement de texte graphique pour Commodore 64.
   Souris 1351 (port 1) ou joystick (port 1 ou 2), police proportionnelle,
   impression MPS-803.
   (c) 2026 LABBEJ27. */
#include <cbm.h>
#include <c64.h>
#include <mouse.h>
#include <string.h>
#include <peekpoke.h>
#include "charmap.h"
#include "strings.h"

/* --- gfx.s --- */
extern unsigned gx, gbase;
extern unsigned char gch, gstyle;
void gfx_init(void);
void draw_glyph(void);
unsigned char __fastcall__ glyph_width(unsigned char code);
void __fastcall__ bm_fill(unsigned addr, unsigned len, unsigned char value);
void __fastcall__ bm_or(unsigned addr, unsigned char value);
void __fastcall__ bm_xormask(unsigned addr, unsigned char mask);
void __fastcall__ bm_move(unsigned dst, unsigned src, unsigned len);
unsigned next_line_asm(void);
extern unsigned nl_pos;
extern unsigned char nl_style;
unsigned next_line_buf(void);
extern unsigned nl_base, nl_len;
extern const unsigned char font_width[];
extern unsigned char nopad, cur_pad;           /* gfx.s : szin : szoköz-nyujtas ki / a kurzor alatti nyujtas */
unsigned gp_adv(unsigned x, unsigned char c, unsigned char st);
void gp_reset(void);
extern unsigned char fsmall;                    /* 1 : kis betukeszlet (gfx.s) */
#define small_font fsmall
static unsigned char fixed_on;                 /* allando szelessegu megjelenites (Style -> Fixed width) */
#ifdef REU
void __fastcall__ font_load(unsigned char small);
static void set_small(unsigned char on);
#endif
extern unsigned cur_addr, cur_n;
extern unsigned char cur_sh, cur_st;
extern unsigned char *cur_ptr;
void cur_sample(void);
extern unsigned char cur_row;
extern unsigned cur_px;
void cur_place(void);
void cursor_off(void);
void nmi_off(void);
extern unsigned char nmi_hit;
void blink_cursor(void);
extern unsigned char col[5], theme_no;
void set_theme(void);
void next_theme(void);
static unsigned char dev = 8;                   /* a lemez egysegszama (8..11) */
#ifdef REU
void __fastcall__ led_theme(unsigned char t);
#endif

#if defined(REU) && !defined(NORTF)
#define RTF                     /* import / export RTF (build REU) */
#endif

#define BOLD      0x01
#define ITALIC    0x02
#define UNDERLINE 0x04

/* Le texte contient des marqueurs de style invisibles ($10 + style) aux seuls
   endroits ou le style change : environ 1 octet par caractere. */
/* Marqueurs (un marqueur = tout l'etat). Etat : bits 0-2 style, 3-5 couleur (CTRL+1..8 : noir, blanc, rouge, cyan, violet,
   vert, bleu, jaune), bit 6 = il y a une couleur, bit 7 = inverse video (RVS : fond de la couleur, lettre de la couleur du papier ;
   alors seul le gras est conserve). Codes : 0x10 | style (anciens PLM) ; 0xC0 | couleur << 3 | style ; inverse : voir gfx.s. */
unsigned char __fastcall__ is_mark(unsigned char c);
unsigned char __fastcall__ mark_state(unsigned char c);
unsigned char __fastcall__ mark_of(unsigned char s);
#define IS_MARK(c) is_mark(c)
#define MARK(s)    mark_of(s)
#define STATE(c)   mark_state(c)
/* Largeur d'un caractere lue directement dans la table de la police
   (un octet par code a partir de 32). Gras : +1 pixel. */
#define CW(c, st)  ((font_width - 32)[c] + ((st) & BOLD))

#define SCREEN    0xE000u
#define COLORS    ((unsigned char *)0xCC00)
#define ROWC(r)    (SCREEN + (r) * 320u)                 /* constante */
static unsigned rowbase(unsigned char r) { return SCREEN + (unsigned)r * 320u; }
#define ROWBASE(r) rowbase((unsigned char)(r))
#define TEXT_X0   8
#define TEXT_W    304
#define TEXT_ROW0 2
#define VISIBLE   22
#define FOOT_ROW  24
#ifdef REU
#ifndef TESTPARAS
#define TESTPARAS 1395UL
#endif
#ifdef MAXDOC_TEST
#ifndef MAXDOC_TEST_N
#define MAXDOC_TEST_N 4000u
#endif
#define MAXDOC    MAXDOC_TEST_N         /* build de test : la place manque avec les crochets de test */
#else
#define MAXDOC    3200u                 /* fenetre en RAM ; le document entier est dans le REU */
#endif
#else
#define MAXDOC    20000u
#endif
#ifdef REU
#define MAXLINES  370                   /* a tabla utan a Save as nevmezo ($C4F0) es az sd_tmp ($C571), $C5F1-tol az SD-modul puffere, $C700-tol a kodja (src/sd.s), $CBC0-nal a 2. sprite */
#else
#define MAXLINES  950
#endif
#define CR        13
#define NOSEL     0xFFFFu
#define PRINT_CARDS_ 60

/* Memoire hors du programme :
   $C080 : debuts de ligne ; $D000 (sous les E/S, lus et ecrits E/S masquees) :
   ancienne mise en page pendant un recalcul, puis presse-papiers. */
#define lstart    ((unsigned *)0xC080)                        /* 2 octets par ligne */
#define lstyle    ((unsigned char *)(0xC080 + 2 * (MAXLINES + 2)))  /* style au debut de chaque ligne */
#define oldstart  ((unsigned *)0xD000)
#define oldstyle  ((unsigned char *)(0xD000 + 2 * (MAXLINES + 2)))
#define CLIP      ((unsigned char *)(0xD000 + 3 * (MAXLINES + 2)))
#define CLIPMAX   760
#ifdef REU
typedef char sd_area_check[1 - 2 * (0xC080 + 3 * (MAXLINES + 2) > 0xC4F0)];
#endif   /* a sorok tablazata nem erhet az SD-modulig */
typedef unsigned long dpos;             /* position dans le document (24 bits utiles) */
/* Noms de la boite Ouvrir : sous les E/S, apres le presse-papiers. */
#ifdef REU
#define NAMEW     44                    /* a lista megjelenitett neve : legfeljebb 40 jel */
#define NAMEBYTES (6 * NAMEW)
#else
#define NAMEW     28
#define NAMEBYTES (13 * 28)
#endif
#define names     ((char (*)[NAMEW])(0xD000 + 3 * (MAXLINES + 2) + CLIPMAX))
#define rawn      ((char (*)[128])((char *)names + NAMEBYTES))   /* az SD-bejegyzesek nyers neve (a meretlekerdezeshez), 127 bajtig */
/* $0334-$03FB, tampon cassette inutilise : petites chaines. */
#define diskmsg   ((char *)0x0334)              /* 41 octets */
#define cmdname   ((char *)0x035D)              /* 24 */
#ifdef REU
#define FMAX      86                            /* a keresett / a csere szoveg legfeljebb ennyi karakter */
#define findtext  ((unsigned char *)0x0200)     /* 87 : a BASIC bevitel-puffere ($0200-$0256), nem hasznalt */
#define reptext   ((unsigned char *)0x07A0)     /* 87 : $07A0-$07F6 ; a led-kod betoltoje ($0400-$079F) nem irja at */
#else
#define findtext  ((unsigned char *)0x02D0)     /* 24 : hors du tampon cassette, que le code des leds ecrase */
#endif
#define filename  ((char *)0x038D)              /* 17, PETSCII */
#define statusbuf ((char *)0x039E)              /* 40 : barre d'etat */
#define inputbuf  ((char *)0x03C6)              /* 40 : saisie, jusqu'a $03ED */

/* Boite aux lettres de test (VICE ou API du C64 Ultimate) :
   1 = clic en x, y ; 4 = clic avec extension de la selection ;
   2 = gele le programme ROM masquee (repond 3) pour que l'API lise l'ecran
   en $E000, jusqu'a ce que l'outil remette 0. */
#define MAILBOX   ((volatile unsigned char *)0x02A7)

/* Couleurs : fond (4 bits bas) et encre (4 bits hauts). */
#define COL_PAGE   col[0]
#define COL_BAR    col[1]
#define COL_MARGIN col[2]
/* Jeux de couleurs, CTRL+fleche gauche passe au suivant : page, barres, marges, bord,
   fleche. Le curseur prend l'encre (bloc) et le fond (lettre) de la page. */
#if defined(KBD_HU) && defined(REU)
#define HUN                             /* clavier HUN : disposition hongroise sur les touches du C64 (src/hunkey.s) */
void __fastcall__ hun_set(unsigned char on);
static unsigned char hun_on;
static unsigned char overwrite;                 /* mode ecrasement (Shift + INST/DEL) */
static void hun_toggle(void);
#endif
static unsigned char sound_on = 1;              /* clic de touche */
static void key_click(void);
#define NTHEMES 4
const unsigned char themes[NTHEMES][5] = {
    { 0x01, 0x0F, 0x0C, COLOR_GRAY1, COLOR_BLACK },     /* noir sur blanc */
    { 0xD0, 0x0D, 0x0B, COLOR_BLACK, COLOR_WHITE },     /* vert sur noir */
    { 0xE6, 0x6E, 0x06, COLOR_LIGHTBLUE, COLOR_WHITE }, /* bleu Commodore */
    { 0x70, 0x07, 0x0B, COLOR_BLACK, COLOR_WHITE },     /* jaune sur noir */
};
#ifdef REU
static const unsigned char accent[NTHEMES] = { COLOR_PURPLE, COLOR_PURPLE, COLOR_RED, COLOR_RED };   /* az E betu tintaja a temakhoz */
static const unsigned char dark_tone[NTHEMES] = { 11, 5, 0, 9 };      /* sotet el / arnyek / csuszka szine temankent */
#endif

unsigned char text[MAXDOC];               /* exporte pour next_line_asm */
/* Tampon d'impression : une ligne du mode Texte, ou la sortie d'une passe du
   mode Graphique. Libre autrement. */
#ifdef REU
#define outbuf ((unsigned char *)0x0540)       /* $0540-$0722 : ecran texte inutilise ($0400 : tampon des rangees) */
#else
static unsigned char outbuf[PRINT_CARDS_ * 8 + 3];
#endif
unsigned doclen;
#ifdef REU
#define RCN        (outbuf[339])                /* legutobbi fajlok : darabszam (0..5) ; a nevek 16 baj. helyen outbuf+340-tol */
#define RCNAME(k)  ((char *)outbuf + 340 + (k) * 28)     /* 28 bajt : 2 szokoz + legfeljebb 25 jel + 0 ; outbuf+340..479 */
#define RC_ITEMS   ((unsigned char *)0xCB40)    /* a File menu sorai (13 mutato) es billentyui : az OVL17 epiti (rc_op_(0)) ; az SD-modul V+64.. szabad helyen ($CB40-$CB7F) */
#define RC_KEYS    ((unsigned char *)0xCB5A)
#define RC_MAP     ((unsigned char *)0xCB74)    /* a File menu sorai : a kanonikus pont (a legutobbiak 100 + sorszam) */
#endif
static unsigned nlines;
static unsigned relayout_last;
static unsigned relayout_from;          /* premiere ligne dont le contenu change */
static unsigned top;
unsigned cursor;                          /* exportes pour gfx.s */
unsigned anchor = NOSEL;
static unsigned char style;
static unsigned char dirty;
#ifdef REU
static dpos cliplen;                    /* presse-papiers dans le REU (ou, sans REU, dans CLIP) */
static dpos c_base, c_cap = CLIPMAX;
static unsigned char clip_st, clip_end, clip_m0;       /* style au debut, a la fin ; le premier octet est-il un marqueur */
static dpos agl;                        /* position globale de l'ancre de la selection (anchor n'est que sa part visible) */
static unsigned char bdel(void);
static void copy_selection(void);
static void cut_selection(void);
static void paste(void);
static void select_all(void);
#else
static unsigned cliplen;
#endif
static unsigned char key;
unsigned wrap_width = TEXT_W;
static unsigned char next_style;             /* style a la fin de next_line() */

#ifdef REU
/* Edition REU : le document entier vit dans le REU (jusqu'a 16 Mo), text[] en
   est une fenetre. Adresses REU lineaires de 24 bits : le debut du document
   ([0, win_base)) est range en bas, a l'adresse = position ; la suite apres la
   fenetre (suf_len octets) en haut, finissant en suf_end. Au-dela de suf_end :
   64 Ko de bloc-notes (impression). reu_move coupe les transferts aux limites
   de banque. Les positions dans la fenetre restent sur 16 bits. */

extern unsigned reu_c64, reu_len;
extern unsigned char reu_addr[3];
extern void reu_stash(void), reu_fetch(void);
extern unsigned char reu_detect(void);
void __fastcall__ ovl_load(unsigned char n);   /* charge l'overlay n (banque de la cartouche) */
#define ROOM     400                    /* place libre minimale dans la fenetre */
#define FILL     (MAXDOC - ROOM - 200)  /* remplissage apres un glissement */
#define STEP     768                    /* taille mini du morceau qui quitte la fenetre */
static void fmove(unsigned dst, unsigned src, unsigned n);      /* nagy blokk mozgatasa a REU DMA-javal (memmove helyett) */
static unsigned char reu_on;
static dpos win_base;                   /* position dans le document de text[0] */
/* Sauvegarde rapide : journal des modifications (dans le REU) -> fichier .bck. Le code est dans l'overlay 3. */
#ifdef CMDMODE
static unsigned char cmd_yes;                   /* parancs-mod : a Upic mar megerositette a figyelmeztetest */
#define CMDMARK(n) POKE(0x02FF, n)              /* (nyomkovetes : a belepes szakasza) */
static unsigned char cmd_on;                    /* parancs-mod : a klasszikus kepernyon nincs dokumentum */
static unsigned char cmd_new;                   /* a parancs uj dokumentumot hozott (new_doc futott) */
#else
#define cmd_yes 0
#define CMDMARK(n)
#endif
static unsigned char op_ok;                     /* le chargement / l'enregistrement qui vient de finir a reussi */
static unsigned char jr_ok;                     /* un journal valide existe (le document a un fichier de base) */
static dpos jr_len, jr_last;                    /* longueur du journal, debut du dernier enregistrement (valide si jr_n) */
static unsigned jr_n;                           /* nombre d'enregistrements (leurs debuts : pile L) */
static dpos jr_base, r_base, l_base, d_base, u_cap;   /* zones du REU : journal, octets supprimes, pile L, pile refaire ; taille du journal */
static unsigned l_max, d_max;
static dpos jr_lp;                              /* dernier enregistrement : position, octets supprimes / inseres */
static unsigned jr_ld, jr_li;
static void jr_log(unsigned a, unsigned del, unsigned n);
static void jr_rem(unsigned a, unsigned n);
static void cursor_moved(void);
static void handle_key(unsigned char k);
static void handle_click(void);
static void kbd_menu(unsigned char m);
static dpos jb, rl;                         /* debut du journal depuis le dernier enregistrement ; octets supprimes gardes (annuler) */
static unsigned char jr_off, bck_skip;
static unsigned char jr_blk, jr_lf;             /* operation en bloc (2 : premiere partie, 1 : suite) ; drapeaux du dernier enregistrement (0x80 bloc, 0x40 suite) */
static unsigned redo_n;                    /* annuler en cours : on ne journalise pas */
static void quick_save(void);
static void bck_saved(void);
static void bck_loaded(void);
static unsigned char rc(unsigned char op);
/* SD / USB du C64 Ultimate : le fichier se lit et s'ecrit par l'interface de commande (UCI), via le
   petit module de src/sd.s, copie en $CC00 au demarrage. sd_on : le document est sur la SD. */
unsigned char __fastcall__ sd_open(unsigned char mode);
unsigned char sd_probe(void), sd_close(void), sd_read(void), sd_write(void), sd_dirbeg(void), sd_dirnext(void);
unsigned char sd_time(void), sd_delete(void), sd_size(void), sd_loadreu(void), sd_savereu(void), sd_getpath(void), sd_abort(void), sd_chdir(void);
#define SD_PATH ((char *)0xCB00)                /* repertoire (absolu) */
#define SD_NAME ((char *)0xC680)                /* nom du fichier, octets bruts : 128 octets (126 au plus, l'Ultimate coupe les noms de la liste a 127), voir sd.cfg */
#define SD_PTR  (*(unsigned *)0xCB80)
#define SD_LEN  (*(unsigned *)0xCB82)
#define SD_SIZE (*(unsigned long *)0xCB84)
#define SD_ATT  (*(unsigned char *)0xCB88)
#define SD_REU  (*(unsigned long *)0xCB8A)
#ifdef CMDMODE
#define REU_RB 0x40000UL                        /* a Upic az also 4 REU-bankot tartja fenn (betukeszlet, RAM-mentes, klasszikus kep, level) */
extern unsigned char reu_base;
#else
#define REU_RB 0UL
#endif
#define SD_RLEN (*(unsigned long *)0xCB8E)
#define SD_ENT  ((unsigned char *)0xC5FF)       /* entree de repertoire : attribut, nom (257 octets) */
#define SD_SV   ((char *)0xCB92)                /* extension sauvee pendant que le nom est celui du .bck */
#define SD_PE   (*(unsigned char *)0xCB9A)
static char sd_title[28];                       /* az SD-n levo dokumentum neve a cimsorhoz (megjelenitesre kesz) */
#define sd_cand ((char *)outbuf + 192)         /* a valasztoban kijelolt SD-nev, 128 bajt (a dokumentum neve csak jovahagyas utan valtozik) */
static char dlabel[4] = "D 8";
static unsigned char sd_on, sd_ok, sd_bad, sd_pk, sd_ca, at12, pk_first;
static void sd_conv(char *d, const unsigned char *s, unsigned char n);       /* sd_ca : a kivalasztott bejegyzes attributuma */
static unsigned char quiet;                     /* pas de dessin (relecture du journal) */
static dpos suf_len;                    /* octets apres la fenetre, dans le REU */
static dpos suf_end;                    /* adresse REU de la fin du suffixe */
#ifdef CMDMODE
/* 26f-U images (docs/IMAGES-DESIGN.md) : the store (95 slots of 8 KB, a slot header at +IMG_HDR) and the raw area (+IMG_RAW, 2 MB) ;
   none under a 16 MB REU. In the text an image is IMG_C, n, k, w (n = $20..$7E : slot n - $20 ; k = $20 + its lines,
   w = $20 + its width / 2 : the image tool writes them, $21 $21 until then). */
extern unsigned char img_bank, rraw[3];           /* reu.s : the store's REU bank (0 : none), the raw area write offset */
void r_picbeg(void);                            /* reu.s, OVERLAY1 : a picture starts / a hex digit / it ends (A : slot) */
void __fastcall__ r_pich(unsigned char c);
void __fastcall__ r_picend(unsigned char n);
void __fastcall__ r_imgbeg(unsigned v);         /* reu.s, OVERLAY6 : the shape text of slot code v & 255, the side v >> 8 */
unsigned char r_imgget(void);                   /* its next piece -> outbuf, the length (0 : the end) */
#define IMG_C    0x0A
#define IIA(o) (((dpos)img_bank << 16) + (o))   /* an offset in the image store's REU bank (its raw area : + $200000) */
static unsigned char rpic, rnop, rimg;          /* \pict group depth, \nonshppict / \shprslt depth, the last slot */
#endif
static unsigned char win_style;         /* style au debut de la fenetre */
static dpos lines_before;               /* lignes avant la fenetre (estimation apres un saut) */
static unsigned bpl_est = 40;           /* octets par ligne, moyenne lissee des fenetres vues */
#ifdef REU
/* Pontos sorszam: a hatterben (a program tetlen) a teljes dokumentumot soronkent vegigtordeljuk, es 2 KB-onkent egy
   ellenorzo pontot (hely, addigi sorok, stilus) taroljuk a REU-ban. Ugrasnal innen indulva a sorszam pontos. */
static unsigned ix_n, ix_max;                   /* ervenyes ellenorzo pontok, kapacitas (0 : nincs index) */
static dpos ix_base, ix_pos, ix_line, ix_tot;   /* a REU teruletete, a futo allapot (hely, sorok), az osszes sor (0 : meg nem ismert) */
static unsigned char ix_sty, ix_st, ix_go;      /* futo stilus, az allapot ervenyes, van tennivalo */
static void ix_tick(void);
static void doc_read(unsigned char *dst, dpos g, unsigned n);
static void ix_reset(void) { ix_n = ix_st = 0; ix_go = 1; ix_tot = 0; }
static void ix_inv(void)                        /* a dokumentum megvaltozott az ablakban */
{
    unsigned k = (unsigned)(win_base >> 11);                    /* az ablak elejetol (az a-t figyelmen kivul hagyva : biztonsagosan keves pontot tart meg) */
    if (ix_n > k) ix_n = k;
    ix_st = 0;
    ix_go = 1;
    ix_tot = 0;
}
#endif
static unsigned char lines_exact = 1;   /* lines_before est exact (pas de saut depuis le debut du document) */
#define fbuf outbuf                     /* lecture du document : 256 octets au plus */
static dpos first_mark;                 /* au plus la position du premier marqueur de style du document */
static dpos sc_lo1, sc_hi;              /* cache de style_at */
static unsigned char sc_st, sc_ok;
#endif

/* JiffyDOS passe au protocole lent des qu'un sprite est actif : on les coupe
   pendant les transferts de fichiers. */
#ifndef REU
#define fo_w() cbm_open(2, dev, 2, cmdname)
#define fw(b, n) cbm_write(2, b, n)
#define fc() cbm_close(2)
#define fr(b, n) cbm_read(2, b, n)
#endif
#ifdef REU
static void disk_busy(unsigned char on);        /* IEC : a nyil elrejtese (JiffyDOS) ; SD / C64U : a nyil homokorra valt, amig var */
#else
#define disk_busy(on) POKE(0xD015, (on) ? 0 : 1)
#endif

static void io_hide(void) { asm("sei"); POKE(0x01, 0x34); }
static void io_show(void) { POKE(0x01, 0x36); asm("cli"); }

/* ------------------------------------------------------------------ */
/* Dessin de base                                                      */

/* Tampon d'une rangee ($0400, ecran texte inutilise) : les lignes y sont dessinees puis copiees
   d'un coup a l'ecran, pour qu'elles ne clignotent pas quand on tape. draw_off != 0 : dessin dans le tampon. */
#ifdef REU
#define LINEBUF   0x0400u
static unsigned draw_off;
#endif

static unsigned put_text(unsigned x, unsigned char row, const char *s, unsigned char st)
{
    gbase = ROWBASE(row);
#ifdef REU
    if (draw_off) gbase = draw_off;
#endif
    gstyle = st;
    while (*s) {
        gch = (unsigned char)*s++;
        gx = x;
        draw_glyph();
        x += glyph_width(gch);
    }
    return x;
}

static unsigned text_width(const char *s, unsigned char st)
{
    unsigned w = 0;
    gstyle = st;
    while (*s) w += glyph_width((unsigned char)*s++);
    return w;
}

static void clear_cells(unsigned char row, unsigned x, unsigned w)
{
    bm_fill(ROWBASE(row) + x, w, 0);
}

static void color_cells(unsigned char row, unsigned char col, unsigned char n, unsigned char c)
{
    memset(COLORS + row * 40 + col, c, n);
}

static void hline(unsigned char row, unsigned x, unsigned w, unsigned char y)
{
    unsigned i;
    for (i = 0; i < w; i += 8) bm_or(ROWBASE(row) + x + i + y, 0xFF);
}

static void vline(unsigned char row, unsigned x, unsigned char mask)
{
    unsigned char y;
    for (y = 0; y < 8; ++y) bm_or(ROWBASE(row) + x + y, mask);
}

static void xor_span(unsigned char row, unsigned x0, unsigned x1)
{
    unsigned card, base = ROWBASE(row);
    unsigned char a, b, mask;
#ifdef REU
    if (draw_off) base = draw_off;
#endif
    for (card = x0 & 0xFFF8u; card < x1; card += 8) {
        a = card < x0 ? (unsigned char)(x0 - card) : 0;
        b = card + 8 > x1 ? (unsigned char)(x1 - card) : 8;
        mask = (unsigned char)((0xFF >> a) & (0xFF << (8 - b)));
        bm_xormask(base + card, mask);
    }
}


static void petscii_to_text(char *dst, const char *src)
{
    unsigned char c;
    while ((c = (unsigned char)*src++) != 0) {
        if (c >= 0x41 && c <= 0x5A) c += 0x20;
        else if (c >= 0xC1 && c <= 0xDA) c -= 0x80;
        *dst++ = c;
    }
    *dst = 0;
}

static char *utoa_simple(char *b, unsigned n)
{
    char tmp[6];
    unsigned char k = 0;
    do { tmp[k++] = (char)('0' + n % 10); n /= 10; } while (n);
    while (k) *b++ = tmp[--k];
    *b = 0;
    return b;
}

#ifdef REU
static char *ultoa_simple(char *b, dpos n)
{
    char tmp[9];
    unsigned char k = 0;
    do { tmp[k++] = (char)('0' + (unsigned char)(n % 10)); n /= 10; } while (n);
    while (k) *b++ = tmp[--k];
    *b = 0;
    return b;
}
#endif

/* ------------------------------------------------------------------ */
/* Mise en page                                                        */

/* Debut de la ligne suivante, a partir de p dans le style st (assembleur,
   gfx.s). next_style recoit le style en vigueur a cette position. */
static unsigned next_line(unsigned p, unsigned char st)
{
    unsigned n;
    nl_pos = p;
    nl_style = st;
    n = next_line_asm();
    next_style = nl_style;
    return n;
}

#ifdef REU
/* Tord a partir de la ligne i, qui commence en s dans le style st. */
static void layout_from(unsigned i, unsigned s, unsigned char st)
{
    unsigned n;
    nlines = i;
    for (;;) {
        lstyle[nlines] = st;
        lstart[nlines++] = s;
        if (nlines >= MAXLINES) break;
        n = next_line(s, st);
        st = next_style;
        if (n >= doclen) {
            if (doclen && text[doclen - 1] == CR && s != doclen) {
                lstyle[nlines] = st;
                lstart[nlines++] = doclen;
            }
            break;
        }
        s = n;
    }
    lstart[nlines] = doclen;
}

static void layout_all(void)
{
    layout_from(0, 0, win_style);
}

#else
static void layout_all(void)
{
    unsigned s = 0, n;
    unsigned char st = 0;
    nlines = 0;
    for (;;) {
        lstyle[nlines] = st;
        lstart[nlines++] = s;
        if (nlines >= MAXLINES) break;
        n = next_line(s, st);
        st = next_style;
        if (n >= doclen) {
            if (doclen && text[doclen - 1] == CR && s != doclen) {
                lstyle[nlines] = st;
                lstart[nlines++] = doclen;
            }
            break;
        }
        s = n;
    }
    lstart[nlines] = doclen;
}
#endif

static unsigned line_of(unsigned p)
{
    unsigned lo = 0, hi = nlines - 1, mid;
    while (lo < hi) {
        mid = (lo + hi + 1) / 2;
        if (lstart[mid] <= p) lo = mid; else hi = mid - 1;
    }
    return lo;
}

/* Style en vigueur pour un caractere tape en p (marqueurs avant p compris). */
static unsigned char style_before(unsigned p)
{
    unsigned i = line_of(p), q;
    unsigned char st = lstyle[i];
    for (q = lstart[i]; q < p; ++q) if (IS_MARK(text[q])) st = STATE(text[q]);
    return st;
}

/* Recalcule les lignes apres le remplacement de [p, old_end) par un texte qui
   finit en new_end. S'arrete des que l'ancienne mise en page est retrouvee. */
static unsigned relayout(unsigned p, unsigned old_end, unsigned new_end, unsigned char *all)
{
    unsigned first, i, j, s, n, oldn = nlines;
    int delta = (int)(new_end - p) - (int)(old_end - p);
    unsigned char st;
    io_hide();
    memcpy(oldstart, lstart, (nlines + 1) * sizeof(unsigned));
    memcpy(oldstyle, lstyle, nlines + 1);
    for (j = 0; j <= oldn; ++j) {
        if (oldstart[j] > p) {
            if (oldstart[j] <= old_end) oldstart[j] = p;
            else oldstart[j] += delta;
        }
    }
    first = line_of(p);
    if (first) --first;
    i = first;
    j = first + 1;
    s = lstart[first];
    st = lstyle[first];
    *all = 0;
    relayout_from = first;
    for (;;) {
        if (i + 1 >= MAXLINES) { nlines = i + 1; break; }
        n = next_line(s, st);
        st = next_style;
        if (n >= doclen) {
            if (doclen && text[doclen - 1] == CR && s != doclen) { lstart[++i] = doclen; lstyle[i] = st; }
            nlines = i + 1;
            break;
        }
        while (j < oldn && oldstart[j] < n) ++j;
        if (j < oldn && oldstart[j] == n && n > new_end && oldstyle[j] == st) {
            memcpy(&lstart[i + 1], &oldstart[j], (oldn - j) * sizeof(unsigned));
            memcpy(&lstyle[i + 1], &oldstyle[j], oldn - j);
            nlines = i + 1 + (oldn - j);
            break;
        }
        if (i == first && n == oldstart[first + 1]) relayout_from = first + 1;
        lstart[++i] = n;
        lstyle[i] = st;
        s = n;
    }
    io_show();
    relayout_last = i;
    lstart[nlines] = doclen;
    if (nlines != oldn) *all = 1;
    return first;
}

/* ------------------------------------------------------------------ */
/* Affichage du document                                               */

static unsigned sel_lo(void) { return anchor == NOSEL ? cursor : (anchor < cursor ? anchor : cursor); }
static unsigned sel_hi(void) { return anchor == NOSEL ? cursor : (anchor < cursor ? cursor : anchor); }
#ifdef REU
/* L'ancre est gardee en position globale (agl) ; anchor est sa part visible dans la fenetre. */
static void anchor_fix(void)
{
    if (anchor == NOSEL) return;
    anchor = agl < win_base ? 0 : agl > win_base + doclen ? doclen : (unsigned)(agl - win_base);
}
static dpos sel_lo_g(void) { dpos c = win_base + cursor; return anchor == NOSEL || c < agl ? c : agl; }
static dpos sel_hi_g(void) { dpos c = win_base + cursor; return anchor == NOSEL || c > agl ? c : agl; }
static unsigned char sel_in_window(void) { return anchor == NOSEL || (agl >= win_base && agl <= win_base + doclen); }
#else
#define anchor_fix()
#endif

#ifdef REU
/* Bekezdes-igazitas : a bekezdes elso bajtja (a CR utan) egy nulla szelessegu vezerlokod : $0B kozep, $0C jobb, $09 sorkizart ; nincs : balra. */
#define AL_J 0x09
#define AL_C 0x0B
#define AL_R 0x0C
unsigned char modkeys(void);                              /* gfx.s : modosito billentyuk a matrixbol */
static void do_menu(unsigned char m, unsigned char item);
unsigned char __fastcall__ is_al(unsigned char c);       /* gfx.s : igazitas-jel ($09, $0B, $0C) ? */
unsigned char __fastcall__ al_of(unsigned char c);       /* gfx.s : 0 bal, 1 kozep, 2 jobb, 3 sorkizart */
#define IS_AL(c) is_al(c)
#define AL_OF(c) al_of(c)
static unsigned char win_al, win_al_ok;         /* az ablak elejen atnyulo bekezdes igazitasa (win_align) */
static unsigned char ln_al, ln_sp, ln_ex, ln_rem, ln_done;
static unsigned ln_off;
static unsigned char win_align(void);
/* A sor bekezdesenek igazitasa : 0 bal, 1 kozep, 2 jobb, 3 sorkizart */
static unsigned char line_al(unsigned i)
{
    unsigned p = lstart[i];
    while (p && text[p - 1] != CR) --p;
    if (p < doclen && IS_AL(text[p])) return AL_OF(text[p]);
    if (!p && win_base) {
        if (!win_al_ok) { win_al = win_align(); win_al_ok = 1; }
        return win_al;
    }
    return 0;
}
/* A sor eltolasa (ln_off) es a sorkizaras szokozonkenti toldasa (ln_ex, az elso ln_rem szokoz +1) : a sor szelessege a vegi szokozok nelkul */
static void geom(unsigned p, unsigned end, unsigned char st, unsigned W)    /* ln_al mar be van allitva ; nyomtataskor is (W = PRINT_W) */
{
    unsigned x = 0, tw = 0, extra;
    unsigned char c, sp = 0, nsp = 0, last = 0;
    ln_off = ln_ex = ln_rem = ln_done = ln_sp = 0;
    if (!ln_al) return;
    gp_reset();
    for (; p < end; ++p) {
        c = text[p];
        if (IS_MARK(c)) { st = STATE(c); continue; }
        if (c == CR) { last = 1; break; }
        x = gp_adv(x, c, st) + CW(c, st);
        if (c == ' ') ++sp; else if (c > ' ') { tw = x; nsp = sp; }
    }
    if (end >= doclen) last = 1;
    if (tw >= W) return;
    extra = W - tw;
    if (ln_al == 1) ln_off = extra >> 1;
    else if (ln_al == 2) ln_off = extra;
    else if (!last && nsp) { ln_sp = nsp; ln_ex = (unsigned char)(extra / nsp); ln_rem = (unsigned char)(extra % nsp); }
}
static void line_geom(unsigned i)
{
    ln_al = line_al(i);
    geom(lstart[i], lstart[i + 1], lstyle[i], TEXT_W);
}
/* A szokoz utani toldas (sorkizaras) */
static unsigned char ln_add(void)
{
    if (ln_done >= ln_sp) return 0;
    return (unsigned char)(ln_ex + (ln_done++ < ln_rem));
}
#endif
static unsigned char cov[40];                  /* a sor celliban az eddigi legnagyobb betu-atfedes (pont) : a cellat a nagyobb atfedesu betu szinezi */
static unsigned char sel_rvs, sel_hide;         /* a kijeloles RVS szoveget tartalmaz : villog (sel_hide : a villogas rejtett fele) */
#ifdef REU
/* CTRL+1..8 szinei temankent : ami nem latszana a papiron, azt latszo szinre cserelem (feher a feheren vilagosszurke, fekete a fekete alapon sotetszurke ...) */
static const unsigned char inkc[NTHEMES][8] = {
    { 0, 15,  2, 3, 4,  5,  6, 7 },     /* fekete a feheren (a sarga az igazi C64-sarga, olivazold) */
    { 11, 1, 10, 3, 4,  5, 14, 7 },     /* zold a feketen */
    { 0,  1, 10, 3, 4, 13, 14, 7 },     /* kek */
    { 11, 1, 10, 3, 4,  5, 14, 7 },     /* sarga a feketen */
};
#endif
#ifdef REU
void __fastcall__ rvs_tail(unsigned from, unsigned to);     /* gfx.s : az RVS-sav vege a betu vegen er veget, nem a cellahataron */
#endif
static void draw_line(unsigned i)
{
    unsigned rvx = 0;
    unsigned char row, st, c, pcell = 0xFF, pweak = 0, psp = 0, pv = 0, ract = 0, rr = 0, f;
    unsigned p, end, x = TEXT_X0, lo = sel_lo(), hi = sel_hi(), rs = 0;
#define SELFLUSH(xe) if ((xe) > rs && !(rr && sel_hide)) xor_span(row, rs, (xe))      /* a kijeloles szakaszai : az RVS-es szakasz villog (sel_hide) */
    if (i < top || i >= top + VISIBLE) return;
    row = (unsigned char)(TEXT_ROW0 + i - top);
#ifdef REU
    draw_off = LINEBUF;
    bm_fill(LINEBUF, 320, 0);
    gbase = LINEBUF;
    color_cells(row, 1, 38, COL_PAGE);
    memset(cov, 0, sizeof cov);
#else
    clear_cells(row, 0, 320);                   /* marges comprises : efface les ombres des menus */
    gbase = ROWBASE(row);
#endif
#ifdef REU
    if (i >= nlines) goto show;
#else
    if (i >= nlines) return;
#endif
    end = lstart[i + 1];
    st = lstyle[i];
    gp_reset();
#ifdef REU
    line_geom(i);
    x = TEXT_X0 + ln_off;
#endif
    if (lo < lstart[i] && hi > lstart[i]) { ract = 1; rs = x; rr = (unsigned char)((st & 0x80) != 0); }     /* a kijeloles a sor elott kezdodott */
    for (p = lstart[i]; p < end; ++p) {
        if (p == hi && ract) { SELFLUSH(x); ract = 0; }
        c = text[p];
        if (IS_MARK(c)) { st = STATE(c); continue; }
        if (p >= lo && p < hi) {
            f = (unsigned char)((st & 0x80) != 0);
            if (!ract) { ract = 1; rs = x; rr = f; }
            else if (rr != f) { SELFLUSH(x); rs = x; rr = f; }
            if (f) sel_rvs = 1;
            if (c == CR) x += 4;
        }
        if (c == CR) break;
        gch = c;
        gstyle = st & 7;
        gx = gp_adv(x, c, st);
#ifdef REU
        if (rvx && (c != ' ' || (st & 0x80))) { rvs_tail(rvx, gx); rvx = 0; }
#endif
#ifdef REU
        if (c >= ' ') draw_glyph();
#else
        draw_glyph();
#endif
        x = gx + CW(c, st);
#ifdef REU
        if (c == ' ') x += ln_add();
#endif
#ifdef REU
        if (st & 0x80) rvx = x;
        if (c != ' ' || (st & 0x80)) {          /* a betu cellainak szine (az utolso betu nyer, de az irasjel nem veszi el a betu cellajat) ; RVS : a szokoz cellai is */
            unsigned char *cc = COLORS + row * 40, k = (unsigned char)(gx >> 3), e = (unsigned char)((x - 1) >> 3), ink = (st & 0x40) ? inkc[theme_no][(st >> 3) & 7] : (unsigned char)(COL_PAGE >> 4), pap = (unsigned char)(COL_PAGE & 15), v, weak = (unsigned char)(c != ' ' && strchr(".,;:!?'\")-", c) != 0);
            v = (st & 0x80) ? (unsigned char)((pap << 4) | ink) : (unsigned char)((ink << 4) | pap);
            if (weak && !pweak && pcell != 0xFF) { if (!psp) v = pv; else if (k == pcell) ++k; }     /* a szo utani irasjel a szo szinet kapja */
            if (e > 38) e = 38;                 /* a 39. oszlop az ascenseme (jobbra igazitott sor szine ne csorduljon bele) */
            for (; k <= e; ++k) {               /* a cellat a tobb pontot lefedo betu szinezi (azonos : a kesobbi) */
                unsigned a = (unsigned)k << 3, b = a + 8, ov;
                if (gx > a) a = gx;
                if (x < b) b = x;
                ov = b - a;
                if (ov >= cov[k]) { cc[k] = v; cov[k] = (unsigned char)ov; }
            }
            pv = v;
            pcell = e;
            pweak = weak;
            psp = (unsigned char)(c == ' ');
        } else psp = 1;
#endif
    }
    if (ract) SELFLUSH(x);
#ifdef REU
    if (rvx) rvs_tail(rvx, 0xFFFF);
show:
    draw_off = 0;
    fmove(ROWBASE(row), LINEBUF, 312);          /* la colonne 39 est l'ascenseur */
#endif
}

static void draw_lines(unsigned from, unsigned to)
{
    unsigned i;
    if (from < top) from = top;
    for (i = from; i <= to && i < top + VISIBLE; ++i) draw_line(i);
}

#ifdef REU
static void draw_sbar(void);
static void sbar_update(void);
#endif

static void draw_text_area(void)
{
    draw_lines(top, top + VISIBLE - 1);
#ifdef REU
    draw_sbar();                                /* draw_line efface la colonne de l'ascenseur */
#endif
}

static unsigned cursor_x(void)
{
    unsigned i = line_of(cursor), p, x = 0;
    unsigned char st = lstyle[i], c;
#ifdef REU
    line_geom(i);
    x = ln_off;
#endif
    gp_reset();
    for (p = lstart[i]; p < cursor; ++p) {
        c = text[p];
        if (IS_MARK(c)) st = STATE(c); else {
            x = gp_adv(x, c, st) + CW(c, st);
#ifdef REU
            if (c == ' ') x += ln_add();
#endif
        }
    }
    cur_pad = 0;                                /* a kurzor alatti betu elotti nyujtas : a kurzor ezt is lefedi */
    for (; p < doclen; ++p) {
        c = text[p];
        if (IS_MARK(c)) { st = STATE(c); continue; }
        if (c < ' ' && c != CR) continue;           /* igazitas-jel */
        if (c != CR) cur_pad = (unsigned char)(gp_adv(x, c, st) - x);
        break;
    }
    return x;
}

/* Curseur : bloc inverse a la Commodore sur le caractere qui suit la position
   d'insertion. Sprite 1 (blanc) : points du caractere relus dans le bitmap ;
   sprite 2 (noir, bloc 47 en $CBC0, libre apres lstyle) : fond plein, dessous. */
#define CUR_BLOCK  ((unsigned char *)0xCBC0)
#ifdef REU
/* Decale le texte d'une rangee, rangee par rangee : la colonne 39 (ascenseur) ne bouge pas. */
static void scroll_text(unsigned a, int step)
{
    unsigned char r;
    unsigned b;
    for (r = VISIBLE - 1; r; --r) {
        b = a + step;
        fmove(a, b, 312);
        memmove((unsigned char *)0xCC01 + ((a - SCREEN) >> 3), (unsigned char *)0xCC01 + ((b - SCREEN) >> 3), 38);   /* a szinek is */
        a = b;
    }
}
#endif
#ifdef REU
/* Ha a kurzor blokkja nem fer el a szoveg jobb szelen (sortores, bekezdesvege : kulonben a gorgetosavban villogna), a szovegterulet utolso cellajaba kerul, es egy
   "ujsor" nyil (return) latszik benne. */
static unsigned char cur_wrap;
void cur_arrow(void);                           /* gfx.s : az ujsor nyil a kurzor sprite-jaiba */
#endif
static void place_cursor(void)
{
    unsigned i = line_of(cursor);
#ifdef REU
    unsigned cx;
#endif

    if (i + 1 == top) {                         /* une ligne plus haut : decale l'image */
#ifdef REU
        scroll_text(ROWC(TEXT_ROW0 + VISIBLE - 1), -320);
#else
        bm_move(ROWC(TEXT_ROW0 + 1), ROWC(TEXT_ROW0), (VISIBLE - 1) * 320u);
#endif
        top = i;
        draw_line(i);
#ifdef REU
        sbar_update();
#endif
    } else if (i == top + VISIBLE) {            /* une ligne plus bas */
#ifdef REU
        scroll_text(ROWC(TEXT_ROW0), 320);
#else
        bm_move(ROWC(TEXT_ROW0), ROWC(TEXT_ROW0 + 1), (VISIBLE - 1) * 320u);
#endif
        ++top;
        draw_line(i);
#ifdef REU
        sbar_update();
#endif
    } else if (i < top) { top = i; draw_text_area(); }
    else if (i >= top + VISIBLE) { top = i - VISIBLE + 1; draw_text_area(); }
    cur_row = (unsigned char)(TEXT_ROW0 + i - top);
#ifdef REU
    cx = cursor_x();
    cur_wrap = cx > TEXT_W - 3;                 /* ennel jobbra mar csak szokoz vagy sorvege allhat : a blokk a gorgetosavba logna */
    cur_px = TEXT_X0 + (cur_wrap ? TEXT_W - 8 : cx);
#else
    cur_px = TEXT_X0 + cursor_x();
#endif
    cur_place();                                /* forme relue a l'allumage */
}

/* Copie du caractere sous le curseur (largeur cherchee dans gfx.s). */
void cursor_sample(void)
{
    cur_st = style_before(cursor);
    cur_ptr = text + cursor;
    cur_n = doclen - cursor;
    cur_sample();
#ifdef REU
    {                                           /* RVS betun a kurzor szinei felcserelve (a sav szinu blokk beleolvadna a savba) : a blokk a papir, a betu a szoveg szine */
        unsigned char p = COL_PAGE & 15, k = (unsigned char)(COL_PAGE >> 4);
        if (cur_st & 0x80) { POKE(0xD028, (cur_st & 0x40) ? inkc[theme_no][(cur_st >> 3) & 7] : k); POKE(0xD029, p); }
        else { POKE(0xD028, p); POKE(0xD029, k); }
    }
    if (cur_wrap) cur_arrow();                  /* ujsor nyil a blokkban */
#endif
}

/* ------------------------------------------------------------------ */
/* Barre d'etat                                                        */

#define STYLE_X 262

/* Barre de titre : nom du document et boutons de style, redessinee seulement
   quand elle change. Barre du bas : ligne et place libre. */
static unsigned char shown_dirty = 255, shown_style = 255;

#ifdef REU
/* A cimsor : a nev (a '*' jellel), majd 7 gomb 18 pontonkent : balra, kozepre, jobbra, sorkizart, B, I, U (a STYLE_X = AL_X + 4 * 18) ; az overlay 15-ben */
#define AL_X 190
static unsigned char shown_al = 255;
static void set_align_(unsigned char al);
static unsigned char clk_t;                     /* az ora utolso lekerdezese (jiffy) */
static char clk_hh[3], clk_mm[3];               /* a kirajzolt ido (a menusor ujrarajzolasa torli : clk_hh[0] = 0) */
static void clock_draw(void);
static void menu_font(unsigned char on);
extern unsigned char ovl_cur;
#pragma code-name (push, "OVERLAY15")
#pragma rodata-name (push, "OVERLAY15")
static void draw_title_(void)
{
    static char letter[2];
    char *buf = statusbuf;
    unsigned x, a, b;
    unsigned char k, j;
    shown_dirty = dirty;
    shown_style = style;
    shown_al = nlines ? line_al(line_of(cursor)) : 0;
    clear_cells(1, 0, 320);
    if (sd_on && filename[0]) strcpy(buf, sd_title);
    else petscii_to_text(buf, filename);
    if (!filename[0]) strcpy(buf, S_UNTITLED);
    k = (unsigned char)strlen(buf);
    while (k && text_width(buf, BOLD) > AL_X - 20) buf[--k] = 0;      /* a nev nem log bele a gombokba */
    x = put_text(6, 1, buf, BOLD);
    if (dirty) put_text(x + 2, 1, "*", BOLD);
    for (k = 0; k < 7; ++k) {
        x = AL_X + k * 18;
        if (k < 4) {
            for (j = 0; j < 4; ++j) {                       /* 4 vonal : hosszu, rovid, hosszu, rovid */
                a = x + 2; b = x + 14;
                if (j & 1) { if (k == 1) { a = x + 4; b = x + 12; } else if (k == 2) a = x + 6; else if (k == 0) b = x + 10; }
                for (; a < b; ++a) bm_or(ROWBASE(1) + (a & 0xFFF8u) + 1 + 2 * j, (unsigned char)(0x80 >> (a & 7)));
            }
        } else {
            letter[0] = S_STYLEKEYS[k - 4];
            put_text(x + 4, 1, letter, (unsigned char)(1 << (k - 4)));
        }
        xor_span(1, x, x + 1);
        xor_span(1, x + 15, x + 16);
        if (k < 4 ? shown_al == k : (style & (1 << (k - 4)))) xor_span(1, x + 1, x + 15);
    }
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void draw_title(void) { unsigned char o = ovl_cur; ovl_load(15); draw_title_(); if (o) ovl_load(o); }
static void clock_draw_(void);
static void clock_draw(void) { unsigned char o = ovl_cur; ovl_load(17); clock_draw_(); if (o) ovl_load(o); }
#else
static void draw_title(void)
{
    static char letter[2];
    char *buf = statusbuf;
    unsigned x;
    unsigned char k;
    shown_dirty = dirty;
    shown_style = style;
    clear_cells(1, 0, 320);
#ifdef REU
    if (sd_on && filename[0]) strcpy(buf, sd_title);
    else
#endif
    petscii_to_text(buf, filename);
    if (!filename[0]) strcpy(buf, S_UNTITLED);
    x = put_text(6, 1, buf, BOLD);
    if (dirty) put_text(x + 2, 1, "*", BOLD);
    for (k = 0; k < 3; ++k) {
        x = STYLE_X + k * 18;
        letter[0] = S_STYLEKEYS[k];
        put_text(x + 4, 1, letter, (unsigned char)(1 << k));
        xor_span(1, x, x + 1);
        xor_span(1, x + 15, x + 16);
        if (style & (1 << k)) xor_span(1, x + 1, x + 15);
    }
}

#endif

#ifdef REU
/* Ascenseur dans la colonne de cartes 39 (x 312..319), rangees de texte : un
   rail fin et un curseur de 16 points dont la position suit le document entier. */
#define SBAR_X  312
#define SBAR_H  (VISIBLE * 8)
/* Etendue de l'ascenseur : le document moins la derniere page (estimee), car
   la derniere position du haut de l'ecran est 22 lignes avant la fin. */
static dpos sbar_range(void)
{
    dpos tot = win_base + doclen + suf_len;
    unsigned last = (doclen / nlines) * VISIBLE;
    return tot > last ? tot - last : 1;
}

/* Curseur de 16 points dont le haut est a ty (0..SBAR_H-16). */
static void draw_thumb(unsigned ty)
{
    unsigned char r, i, *p;
    unsigned y;
    for (r = 0; r < VISIBLE; ++r) {
        p = (unsigned char *)ROWBASE(TEXT_ROW0 + r) + SBAR_X;
        y = r * 8;
        for (i = 0; i < 8; ++i, ++y) p[i] = (y >= ty && y < ty + 16) ? 0xFF : 0x00;
    }
}

/* Tant que tout le document est dans la fenetre, l'ascenseur compte en lignes
   (exact) ; sinon en octets. */
#define SBAR_LINES (!win_base && !suf_len)

/* Position du curseur pour le haut de l'ecran actuel. */
static unsigned sbar_ty(void)
{
    dpos R, pos;
    if (SBAR_LINES) { R = nlines > VISIBLE ? nlines - VISIBLE : 1; pos = top; }
    else { R = sbar_range(); pos = win_base + lstart[top]; }
    if (pos > R) pos = R;
    while (R > 400) { R >>= 1; pos >>= 1; }
    return (unsigned)pos * (SBAR_H - 16) / (unsigned)R;
}

static unsigned shown_ty = 0xFFFF;

static void draw_sbar(void)
{
    unsigned ty = sbar_ty();
    shown_ty = ty;
#ifdef REUTEST
    *(unsigned *)0x02B6 = ty;
#endif
    draw_thumb(ty);
}
#endif

#ifdef REU
static void sbar_update(void)
{
    if (sbar_ty() != shown_ty) draw_sbar();
}
#endif

static void draw_status(void)
{
    char *buf = statusbuf, *b;
#ifdef REU
    if (dirty != shown_dirty || style != shown_style || (nlines && line_al(line_of(cursor)) != shown_al)) draw_title();
#else
    if (dirty != shown_dirty || style != shown_style) draw_title();
#endif
#ifdef REU
    draw_off = LINEBUF;
    bm_fill(LINEBUF, 320, 0);
#else
    clear_cells(FOOT_ROW, 0, 320);
#endif
    b = buf;
#ifdef REU
    strcpy(b, small_font ? S_LINE " " : "L ");     /* nagy betuvel csak "L" (hogy ne logjon bele a tobbi kijelzesbe) */
    b += strlen(b);
    if (!lines_exact) *b++ = '~';                /* apres un saut, le numero est une estimation */
    b = ultoa_simple(b, lines_before + line_of(cursor) + 1);
    if (ix_tot) {                                /* az osszes sor: ha az index mar kesz */
        *b++ = '/';
        ultoa_simple(b, ix_tot);
    }
#else
    strcpy(b, S_LINE " ");
    b = utoa_simple(b + strlen(b), line_of(cursor) + 1);
    *b++ = '/';
    utoa_simple(b, nlines);
#endif
    put_text(6, FOOT_ROW, buf, 0);
#ifdef HUN
    put_text(150, FOOT_ROW, hun_on ? "HUN" : "C64", BOLD);
    put_text(130, FOOT_ROW, overwrite ? "O" : "I", BOLD);
#endif
#ifdef REU
    {
        dpos nc = win_base + doclen + suf_len;                              /* kb. karakterszam (a stilusjelek is benne vannak) */
        strcpy(ultoa_simple(buf, nc), nc > 1 ? S_CHARS : S_CHAR);          /* 0 es 1: char, utana chars */
    }
#else
    strcpy(buf, S_FREE " ");
    utoa_simple(buf + strlen(buf), MAXDOC - doclen);
#endif
    put_text(314 - text_width(buf, 0), FOOT_ROW, buf, 0);
#ifdef REU
    draw_off = 0;
    bm_move(ROWBASE(FOOT_ROW), LINEBUF, 320);
    sbar_update();
#endif
}

#ifdef REU
/* Barre de progression dans la ligne d'etat pendant les longs transferts de fichiers (chargement, enregistrement). */
#define PG_X0 112                       /* cadre : x = 112 ... 311, remplissage en dedans */
#define PG_W  198
static unsigned pg_step, pg_units, pg_acc, pg_x;     /* pg_step = 0 : pas de barre */

static void pg_fill(unsigned x0, unsigned x1)
{
    unsigned char c0 = (unsigned char)(x0 >> 3);
    color_cells(FOOT_ROW, c0, (unsigned char)(((x1 - 1) >> 3) - c0 + 1), accent[theme_no]);    /* kitoltes : a cellak papirja a hangsulyszin */
}
static void pg_begin(const char *label, dpos total)
{
    pg_units = pg_acc = pg_x = 0;
    pg_step = total ? (unsigned)((total >> 8) / PG_W) + 1 : 0;      /* total en unites de 256 octets */
    if (!pg_step) return;
    draw_off = 0;
    clear_cells(FOOT_ROW, 0, 320);
    put_text(6, FOOT_ROW, label, 0);
    color_cells(FOOT_ROW, PG_X0 >> 3, 25, dark_tone[theme_no]);         /* a palya : sotet cellak (papir = sotet) */
}

static void pg_add(unsigned k)
{
    unsigned x;
    if (!pg_step) return;
    pg_acc += k;
    if (pg_acc < 256) return;
    pg_units += pg_acc >> 8;
    pg_acc &= 255;
    x = pg_units / pg_step;
    if (x > PG_W) x = PG_W;
    if (x > pg_x) { pg_fill(PG_X0 + 1 + pg_x, PG_X0 + 1 + x); pg_x = x; }
}

static void pg_end(void)
{
    if (!pg_step) return;
    pg_step = 0;
    color_cells(FOOT_ROW, 0, 40, COL_BAR);
    draw_status();
}
#endif

/* ------------------------------------------------------------------ */
/* Menus et panneaux                                                   */

#ifdef REU
#define NMENUS 7
#define M_COLOR 3
#define M_ALIGN 4
#define M_PRINT 5
#define M_HELP 6
static const char *const menu_title[NMENUS] = { S_MENU0, S_MENU1, S_MENU2, S_MENUC, S_MENUA, S_MENU3, S_MENU4 };
#else
#define NMENUS 5
#define M_COLOR 99
#define M_ALIGN 98
#define M_PRINT 3
#define M_HELP 4
static const char *const menu_title[NMENUS] = { S_MENU0, S_MENU1, S_MENU2, S_MENU3, S_MENU4 };
#endif
#define MENUW 13
#ifdef REU
#pragma rodata-name (push, "OVERLAY10")
#endif
static const char ms_S_NEW[] = S_NEW;
static const char ms_S_OPEN[] = S_OPEN;
static const char ms_S_RELOAD[] = S_RELOAD;
static const char ms_S_RELOADB[] = S_RELOADB;
static const char ms_S_QSAVE[] = S_QSAVE;
static const char ms_S_SAVE[] = S_SAVE;
static const char ms_S_SAVEAS[] = S_SAVEAS;
static const char ms_S_CUT[] = S_CUT;
static const char ms_S_COPY[] = S_COPY;
static const char ms_S_PASTE[] = S_PASTE;
static const char ms_S_SELALL[] = S_SELALL;
static const char ms_S_FIND[] = S_FIND;
static const char ms_S_FINDNEXT[] = S_FINDNEXT;
static const char ms_S_UNDO[] = S_UNDO;
static const char ms_S_REDO[] = S_REDO;
static const char ms_S_DELFWD[] = S_DELFWD;
static const char ms_S_LINEEND[] = S_LINEEND;
static const char ms_S_TABK[] = S_TABK;
static const char ms_S_PLAIN[] = S_PLAIN;
static const char ms_S_BOLD[] = S_BOLD;
static const char ms_S_ITALIC[] = S_ITALIC;
static const char ms_S_UNDERLINE[] = S_UNDERLINE;
static const char ms_S_RVSON[] = S_RVSON;
static const char ms_S_RVSOFF[] = S_RVSOFF;
static const char ms_S_COLORS[] = S_COLORS;
static const char ms_S_SMALL[] = S_SMALL;
static const char ms_S_FIXED[] = S_FIXED;
static const char ms_S_PGRAPH[] = S_PGRAPH;
static const char ms_S_PTEXT[] = S_PTEXT;
static const char ms_S_PWIDE[] = S_PWIDE;
static const char ms_S_ABOUT[] = S_ABOUT;
static const char ms_S_KBD[] = S_KBD;
static const char ms_S_CLICK[] = S_CLICK;
static const char ms_S_OVERWR[] = S_OVERWR;
static const char ms_S_MENUKEY[] = S_MENUKEY;
static const char ms_empty[] = "";
static const char ms_F1[] = "F1";
static const char ms_F6[] = "F6";
static const char ms_F2[] = "F2";
static const char ms_F4[] = "F4";
static const char ms_F8[] = "F8";
static const char ms_RESTORE[] = "RESTORE";
static const char ms_SHIFT_RESTORE[] = "SHIFT+RESTORE";
static const char ms_SHIFT_HOME[] = "SHIFT+HOME";
static const char ms_HOME[] = "HOME";
static const char ms_CTRL_I[] = "CTRL+I";
static const char ms_CTRL_N[] = "CTRL+N", ms_CTRL_O[] = "CTRL+O", ms_CTRL_S[] = "CTRL+S", ms_CTRL_A[] = "CTRL+A", ms_CTRL_F[] = "CTRL+F", ms_CTRL_P[] = "CTRL+P";
static const char ms_C__F1[] = "C=+F1", ms_C__F3[] = "C=+F3", ms_C__F5[] = "C=+F5", ms_C__F7[] = "C=+F7";
static const char ms_F3[] = "F3";
static const char ms_F5[] = "F5";
static const char ms_F7[] = "F7";
static const char ms_CTRL_9[] = "CTRL+9";
static const char ms_CTRL_0[] = "CTRL+0";
static const char ms_CTRL__[] = "CTRL+<";
static const char ms_C__SPACE[] = "C=+SPACE";
static const char ms_SHIFT_DEL[] = "SHIFT+DEL";
static const char ms_RUN_STOP[] = "RUN/STOP";
#ifdef REU
static const char cn0[] = S_C0, cn1[] = S_C1, cn2[] = S_C2, cn3[] = S_C3, cn4[] = S_C4, cn5[] = S_C5, cn6[] = S_C6, cn7[] = S_C7;
static char ckey[] = "CTRL+1";
static const char al0[] = S_AL0, al1[] = S_AL1, al2[] = S_AL2, al3[] = S_AL3;
#endif
static const char *const menu_items[NMENUS][MENUW] = {
#ifdef RTF
    { ms_S_NEW, ms_S_OPEN, ms_S_RELOAD, ms_S_RELOADB, ms_S_QSAVE, ms_S_SAVE, ms_S_SAVEAS, 0 },
#else
    { ms_S_NEW, ms_S_OPEN, ms_S_SAVE, ms_S_SAVEAS, 0 },
#endif
#ifdef REU
    { ms_S_UNDO, ms_S_REDO, ms_S_CUT, ms_S_COPY, ms_S_PASTE, ms_S_SELALL, ms_S_FIND, ms_S_FINDNEXT, ms_S_DELFWD, ms_S_LINEEND, ms_S_TABK,
#ifdef HUN
      ms_S_OVERWR,
#endif
      0 },
#else
    { ms_S_CUT, ms_S_COPY, ms_S_PASTE, ms_S_SELALL, ms_S_FIND, ms_S_FINDNEXT, 0 },
#endif
#ifdef REU
    { ms_S_PLAIN, ms_S_BOLD, ms_S_ITALIC, ms_S_UNDERLINE, ms_S_RVSON, ms_S_RVSOFF, ms_S_COLORS, ms_S_SMALL, ms_S_FIXED, 0 },
#else
    { ms_S_PLAIN, ms_S_BOLD, ms_S_ITALIC, ms_S_UNDERLINE, 0 },
#endif
#ifdef REU
    { cn0, cn1, cn2, cn3, cn4, cn5, cn6, cn7, 0 },
    { al0, al1, al2, al3, 0 },
#endif
    { ms_S_PGRAPH, ms_S_PTEXT, ms_S_PWIDE, 0 },
#if defined(HUN) && defined(REU)
    { ms_S_ABOUT, ms_S_KBD, ms_S_CLICK, ms_S_MENUKEY, 0 },
#elif defined(HUN)
    { ms_S_ABOUT, ms_S_KBD, ms_S_CLICK, ms_S_OVERWR, ms_S_MENUKEY, 0 },
#elif defined(REU)
    { ms_S_ABOUT, ms_S_CLICK, ms_S_MENUKEY, 0 },
#else
    { ms_S_ABOUT, 0 },
#endif
};
/* A billentyuk : nagybetus nevek '+'-szal elvalasztva, a menu sapkakent rajzolja ('<' : balra nyil). */
static const char *const menu_keys[NMENUS][MENUW] = {
#ifdef RTF
    { ms_CTRL_N, ms_CTRL_O, ms_empty, ms_empty, ms_F1, ms_CTRL_S, ms_empty, 0 },
#else
    { ms_empty, ms_empty, ms_F1, ms_empty, 0 },
#endif
#ifdef REU
    { ms_RESTORE, ms_SHIFT_RESTORE, ms_F6, ms_F2, ms_F4, ms_CTRL_A, ms_CTRL_F, ms_F8, ms_SHIFT_HOME, ms_HOME, ms_CTRL_I,
#ifdef HUN
      ms_SHIFT_DEL,
#endif
      0 },
#else
    { ms_F6, ms_F2, ms_F4, ms_empty, ms_empty, ms_F8, 0 },
#endif
#ifdef REU
    { ms_empty, ms_F3, ms_F5, ms_F7, ms_CTRL_9, ms_CTRL_0, ms_CTRL__, ms_empty, ms_empty, 0 },
#else
    { ms_empty, ms_F3, ms_F5, ms_F7, 0 },
#endif
#ifdef REU
    { ckey, ckey, ckey, ckey, ckey, ckey, ckey, ckey, 0 },       /* a szamot a run_menu_ irja be */
    { ms_C__F1, ms_C__F3, ms_C__F5, ms_C__F7, 0 },
#endif
    { ms_CTRL_P, ms_empty, ms_empty, 0 },
#if defined(HUN) && defined(REU)
    { ms_empty, ms_C__SPACE, ms_empty, ms_RUN_STOP, 0 },
#elif defined(HUN)
    { ms_empty, ms_C__SPACE, ms_empty, ms_SHIFT_DEL, ms_RUN_STOP, 0 },
#elif defined(REU)
    { ms_empty, ms_empty, ms_RUN_STOP, 0 },
#else
    { ms_empty, 0 },
#endif
};
#ifdef REU
#pragma rodata-name (pop)
#endif
static unsigned menu_x[NMENUS + 1];
static unsigned char menu_kb, menu_next;        /* billentyuzetes menu : nyitas, a kovetkezo menu (1-tol) */

#ifdef REU
/* A menuk (menusor es lenyilo menuk) mindig a kis betukeszlettel rajzolodnak, a nagy betuvel is (hogy a 7 menu elferjen). */
static unsigned char mf;
static void font_fix(void);
static void menu_font(unsigned char on)
{
    if (on == mf) return;
    mf = on;
    if (small_font && !fixed_on) return;          /* mar a nyers kis betukeszlet van betoltve */
    if (on) font_load(1);
    else { font_load(small_font); if (fixed_on) font_fix(); }
}
#endif
static void draw_menubar(void)
{
    unsigned char m;
    unsigned x = 8;
#ifdef REU
    unsigned char was = mf;
    menu_font(1);
#endif
    clear_cells(0, 0, 320);
#ifdef REU
    clk_hh[0] = 0;                              /* az ora is torlodott : a kovetkezo lekerdezes ujrarajzolja */
    clk_t = (unsigned char)(PEEK(0xA2) + 6);
#endif
    for (m = 0; m < NMENUS; ++m) {
        menu_x[m] = x;
        put_text(x + 4, 0, menu_title[m], 0);
        x += (text_width(menu_title[m], 0) + 16) & 0xFFF8u;
    }
    menu_x[NMENUS] = x;
#ifdef REU
    put_text(304 - text_width("Plum", BOLD), 0, "Plum", BOLD);
    put_text(304, 0, "E", BOLD);                        /* az E a sajat cellajaban van : szine temankent kulon (page_colors) */
    menu_font(was);
#else
    put_text(320 - 8 - text_width("Plume", BOLD), 0, "Plume", BOLD);
#endif
}

static void page_colors(unsigned char text)       /* text = 0 : a szovegsorok szinei maradnak (a menu bezarasa csak a takart sorokat rajzolja ujra) */
{
    unsigned char r;
#ifdef REU
    color_cells(0, 0, 40, (unsigned char)((COL_BAR & 0xF0) | 1));                     /* menusor : vilagos savos tonus */
    color_cells(0, 38, 1, (unsigned char)((accent[theme_no] << 4) | 1));               /* a PlumE "E" betuje */
#else
    color_cells(0, 0, 40, COL_BAR);
#endif
    color_cells(1, 0, 40, COL_BAR);
    color_cells(FOOT_ROW, 0, 40, COL_BAR);
    for (r = TEXT_ROW0; r < FOOT_ROW; ++r) {
        color_cells(r, 0, 1, COL_MARGIN);
        if (text) color_cells(r, 1, 38, COL_PAGE);
#ifdef REU
        color_cells(r, 39, 1, (unsigned char)((dark_tone[theme_no] << 4) | (COL_BAR & 15)));   /* gorgetosav : hatterszinu palya, sotet csuszka */
#else
        color_cells(r, 39, 1, COL_MARGIN);
#endif
    }
}

static void redraw_all(void)
{
#ifdef CMDMODE
    if (cmd_on) return;                         /* parancs-mod : a dokumentum a Upic kepen latszik */
#endif
    shown_dirty = 255;
    page_colors(1);
    draw_menubar();
    draw_status();
    draw_text_area();
    place_cursor();
}

#ifdef REU
/* Arnyek-cella: megtartja a hatterszinet (papir), tintaja a sotet ; a bitmap-ja v. */
/* Egyszinu vekony keretu doboz: row..row+rows-1, x, w ; fillc a belso cellak szine, a keret cellai a sotet tintat kapjak a belso papirjan. */
static void box(unsigned char row, unsigned char rows, unsigned x, unsigned w, unsigned char fillc)
{
    unsigned char c = (unsigned char)(x >> 3), n = (unsigned char)(w >> 3), r, e = (unsigned char)(row + rows);
    unsigned char dk = (unsigned char)((dark_tone[theme_no] << 4) | (fillc & 15));
    for (r = row; r < e; ++r) {
        color_cells(r, c, n, fillc);
        clear_cells(r, x, w);
        vline(r, x, 0x80);
        vline(r, x + w - 8, 0x01);
        color_cells(r, c, 1, dk);
        color_cells(r, (unsigned char)(c + n - 1), 1, dk);
    }
    color_cells(row, c, n, dk);
    color_cells((unsigned char)(e - 1), c, n, dk);
    hline(row, x, w, 0);
    hline((unsigned char)(e - 1), x, w, 7);
}
#define outline_box(row, rows, x, w) box(row, rows, x, w, COL_PAGE)
static void shade(unsigned char r, unsigned char col, unsigned char v)
{
    unsigned char *a = COLORS + r * 40 + col;
    *a = (unsigned char)((dark_tone[theme_no] << 4) | (*a & 15));
    bm_fill(ROWBASE(r) + ((unsigned)col << 3), 8, v);
}
/* Ablak: egyszinu, zart vekony keret + vekony (2 kepponttos) arnyek jobbra es lent. */
static void panel(unsigned char row, unsigned char rows, unsigned x, unsigned w)
{
    unsigned char r, k, c = (unsigned char)(x >> 3), n = (unsigned char)(w >> 3), e = (unsigned char)(row + rows);
    cursor_off();
    box(row, rows, x, w, COL_BAR);
    for (r = row; r < e; ++r) shade(r, (unsigned char)(c + n), r == row ? 0 : 0xC0);
    for (k = 0; k <= n; ++k) shade(e, (unsigned char)(c + k), 0);          /* alsó arnyek: a keret alatti sor cellainak elso ket kepponttsora */
    hline(e, x, w, 0);
    hline(e, x, w, 1);
    bm_or(ROWBASE(e) + x + w, 0xC0);                                      /* a sarok-cellaban csak 2 kepponttnyi */
    bm_or(ROWBASE(e) + x + w + 1, 0xC0);
}
#else
static void panel(unsigned char row, unsigned char rows, unsigned x, unsigned w)
{
    unsigned char r, e = (unsigned char)(row + rows);
    unsigned a;
    cursor_off();
    for (r = row; r < e; ++r) {
        color_cells(r, (unsigned char)(x / 8), (unsigned char)(w / 8 + 1), COL_PAGE);
        clear_cells(r, x, w);
        vline(r, x, 0x80);
        vline(r, x + w - 8, 0x01);
        bm_fill(ROWBASE(r) + x + w, 8, r == row ? 0 : 0xC0);
    }
    hline(row, x, w, 0);
    hline((unsigned char)(e - 1), x, w, 7);
    if (e < 25) {
        color_cells(e, (unsigned char)(x / 8), (unsigned char)(w / 8 + 1), COL_PAGE);
        a = ROWBASE(e) + x;
        bm_fill(a + 8, w, 0);
        hline(e, x + 8, w, 0);
        hline(e, x + 8, w, 1);
        bm_fill(a + w, 2, 0xC0);                  /* l'ombre du bas s'arrete avec celle de droite */
    }
}

#endif

/* ------------------------------------------------------------------ */
/* Souris et clavier                                                   */

static struct mouse_info mi;
static unsigned mouse_x;
static unsigned char mouse_y, clicked, extend, held, last_buttons;
/* Joystick : le pointeur avance d'un pixel par image, puis accelere. */
unsigned char joy_read(void);
extern unsigned char joy_p1;
#ifndef REU
#define KB_TOUCH()
#endif
static unsigned char joy_speed, joy_tick, joy_hold, hold_a2, wheel, wheel_last, wheel_t, wheel_n;
#ifdef REU
static unsigned char kb_idle, led_kb;         /* billentyuzet-LED : csend (kepek), az LED allapota */
#define KB_TOUCH() (kb_idle = 100)
static unsigned char click_hold, click_n;     /* double / triple clic : images restantes, nombre de clics */
static unsigned click_p;
#endif

static void poll_mouse(void)
{
    unsigned char j, s;
    clicked = 0;
    extend = 0;
    if (MAILBOX[0] == 2) {
        asm("sei");
        POKE(0x01, 0x35);
        MAILBOX[0] = 3;
        while (MAILBOX[0] == 3) { }
        POKE(0x01, 0x36);
        asm("cli");
    }
    if (MAILBOX[0] == 1 || MAILBOX[0] == 4) {
        mouse_x = MAILBOX[1] | (MAILBOX[2] << 8);
        mouse_y = MAILBOX[3];
        extend = MAILBOX[0] == 4;
        MAILBOX[0] = 0;
        clicked = 1;
        held = 0;
        return;
    }
    mouse_info(&mi);
    mouse_x = mi.pos.x;
    mouse_y = (unsigned char)mi.pos.y;
    j = joy_read();
    if (PEEK(0xA2) != hold_a2) { hold_a2 = PEEK(0xA2); if (joy_hold) --joy_hold;
#ifdef REU
        if (click_hold) --click_hold;
        if (kb_idle) --kb_idle;
#endif
    }
    if (joy_p1) joy_hold = 6;
#ifdef DBGKEY
    if (joy_p1) { if (joy_p1 == 4 || joy_p1 == 8) ++*(unsigned char *)0x02B9; else ++*(unsigned char *)0x02BA; }
#endif
    /* Molette de la souris USB (mode Mouse + Wheel du C64U) : impulsions gauche (haut) / droite (bas)
       sur le port 1, avec du bruit 0x1F ; elles ne bougent pas le pointeur. */
    if (joy_p1 == 4 || joy_p1 == 8 || joy_p1 == 0x1F) {
        /* une impulsion (bit 2 ou 3, avec du bruit 0x1F) = une ligne ; le nombre d'impulsions par cran
           se regle sur le C64U : Mouse Wheel Sensitivity */
        if (joy_p1 != 0x1F && joy_p1 != wheel_last) {
            wheel_last = joy_p1;
            wheel = joy_p1;
            s = PEEK(0xA2) - wheel_t;               /* acceleration : crans rapproches = plus de lignes */
            wheel_t = PEEK(0xA2);
            wheel_n = s < 3 ? 8 : s < 6 ? 4 : s < 12 ? 2 : 1;
        }
        j = 0;
    } else wheel_last = 0;
    if (!(j & 0x0F)) joy_speed = 0;
    else if (PEEK(0xA2) != joy_tick) {
        joy_tick = PEEK(0xA2);
        if (joy_speed < 48) ++joy_speed;
        s = 1 + (joy_speed >> 4);         /* 1 a 4 pixels par image */
        if (j & 4) mouse_x = mouse_x > s ? mouse_x - s : 0;
        if (j & 8) { mouse_x += s; if (mouse_x > 319) mouse_x = 319; }
        if (j & 1) mouse_y = mouse_y > s ? mouse_y - s : 0;
        if (j & 2) { mouse_y += s; if (mouse_y > 199) mouse_y = 199; }
        mouse_move(mouse_x, mouse_y);
    }
    held = (j & 0x10) || (mi.buttons & MOUSE_BTN_LEFT);
    if (held && !last_buttons) clicked = 1;
    last_buttons = held;
}


/* Un joystick branche au port 1 se lit sur les memes fils que le clavier :
   le KERNAL y voit des touches fantomes (DEL, RETURN...). On les jette tant
   que ce joystick bouge, et un instant apres. */
#ifdef KBD_HU
static unsigned char hu_key(void);
static unsigned char hu_last;
#endif

static unsigned char read_key(void)
{
#ifdef KBD_HU
    unsigned char k;
#endif
    if (joy_hold) {
#ifdef DBGKEY
        if (PEEK(198)) ++*(unsigned char *)0x02B8;     /* touche perdue : tampon purge */
#endif
        POKE(198, 0);
        return 0;
    }
#ifdef KBD_HU
    /* Tant que C= est enfoncee, on jette ce que le KERNAL a pu mettre dans
       son tampon : sa couche C= ne fait pas Shift, et notre lecture de la
       matrice pendant sa scrutation peut lui donner des touches fantomes. */
    k = hu_key();
    if (k || hu_last != 0xFF) {         /* C= tenue, ou touche lue */
        POKE(198, 0);
        return k;
    }
    k = cbm_k_getin();
    if ((PEEK(0x028D) & 2) && (k == 0x1D || k == 0x9D || k == 0x11 || k == 0x91)) return 0;     /* C= + kurzor : a KERNAL kodja nem torolheti a kijelolest */
    return k;
#else
    return cbm_k_getin();
#endif
}

/* ------------------------------------------------------------------ */
/* Boites de dialogue                                                  */

#ifdef REU
#define MAXFILES 6                       /* a valasztoban 6 bejegyzes fer egy oldalra (fejlec-sor + 6) */
#else
#define MAXFILES 13
#endif
#define DLG_ROW  7
#define DLG_X    40
#define DLG_W    240
#define BTN_W    72

static void dialog(unsigned char rows, const char *title)
{
#ifdef REU
    panel(DLG_ROW, rows, DLG_X, DLG_W);
    if (title) put_text(DLG_X + 16, DLG_ROW + 1, title, BOLD);
#else
    unsigned char y;
    unsigned w;
    panel(DLG_ROW, rows, DLG_X, DLG_W);
    for (y = 2; y < 7; y += 2) hline(DLG_ROW, DLG_X + 8, DLG_W - 16, y);
    if (title) {
        w = (text_width(title, BOLD) + 16) & 0xFFF8u;
        clear_cells(DLG_ROW, DLG_X + (DLG_W - w) / 2, w);
        put_text(DLG_X + (DLG_W - w) / 2 + 4, DLG_ROW, title, BOLD);
    }
#endif
}

#ifdef REU
/* Gomb (3 sor: row-1, row, row+1): vilagos felso/bal es sotet also/jobb vekony vonal, atlos (45 fokos) sarok jobb felul es bal alul. A lenyomott gomb
   ugyanazt a hatterszint kapja, csak a vonalai fordulnak meg. A cellak ket szinuek: a szoveges sor szeli cellai a vonal szinet viselik. */
static void diag_cell(unsigned char r, unsigned x)
{
    unsigned char k, *p = (unsigned char *)ROWBASE(r) + x;
    for (k = 0; k < 8; ++k) p[k] = (unsigned char)(0x80 >> k);
}
#ifdef REU
extern unsigned char ovl_cur;
#pragma code-name (push, "OVERLAY14")
#pragma rodata-name (push, "OVERLAY14")
static void button_w_(unsigned x, unsigned char row, unsigned w, const char *label, unsigned char pressed)
#else
static void button_w(unsigned x, unsigned char row, unsigned w, const char *label, unsigned char pressed)
#endif
{
    unsigned char c = (unsigned char)(x >> 3), n = (unsigned char)(w >> 3), i, t, b, f = COL_BAR & 15, st = w == BTN_W ? BOLD : 0;
    t = pressed ? dark_tone[theme_no] : 1;
    b = pressed ? 1 : dark_tone[theme_no];
    for (i = 0; i < 3; ++i) clear_cells((unsigned char)(row - 1 + i), x, w);
    color_cells((unsigned char)(row - 1), c, n, (unsigned char)((t << 4) | f));
    color_cells((unsigned char)(row + 1), c, n, (unsigned char)((b << 4) | f));
    color_cells(row, c, n, COL_BAR);
    color_cells(row, c, 1, (unsigned char)((t << 4) | f));
    color_cells(row, (unsigned char)(c + n - 1), 1, (unsigned char)((b << 4) | f));
    hline((unsigned char)(row - 1), x, w - 8, 0);                         /* felso vonal es bal el */
    vline((unsigned char)(row - 1), x, 0x80);
    diag_cell((unsigned char)(row - 1), x + w - 8);                       /* jobb felso sarok */
    vline(row, x, 0x80);                                                  /* szoveges sor: bal / jobb el */
    vline(row, x + w - 8, 0x01);
    diag_cell((unsigned char)(row + 1), x);                               /* bal also sarok */
    hline((unsigned char)(row + 1), x + 8, w - 8, 7);                     /* also vonal es jobb el */
    vline((unsigned char)(row + 1), x + w - 8, 0x01);
    put_text(x + (w - text_width(label, st)) / 2 + pressed, row, label, st);
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void button_w(unsigned x, unsigned char row, unsigned w, const char *label, unsigned char pressed)
{
    unsigned char o = ovl_cur;
    ovl_load(14);
    button_w_(x, row, w, label, pressed);
    if (o) ovl_load(o);
}
#endif
static void button(unsigned x, unsigned char row, const char *label) { button_w(x, row, BTN_W, label, 0); }
#else
static void button(unsigned x, unsigned char row, const char *label)
{
    unsigned a = ROWBASE(row) + x;
    hline((unsigned char)(row - 1), x + 8, BTN_W - 16, 6);
    hline((unsigned char)(row + 1), x + 8, BTN_W - 16, 1);
    vline(row, x, 0x10);
    vline(row, x + BTN_W - 8, 0x08);
    bm_or(a - 320 + 7, 0x0F);
    bm_or(a - 320 + BTN_W - 8 + 7, 0xF0);
    bm_or(a + 320, 0x0F);
    bm_or(a + 320 + BTN_W - 8, 0xF0);
    put_text(x + (BTN_W - text_width(label, BOLD)) / 2, row, label, BOLD);
}

#endif

static unsigned char on_button(unsigned x, unsigned char row)
{
    return clicked && mouse_x >= x && mouse_x < x + BTN_W
        && mouse_y / 8 + 1 >= row && mouse_y / 8 <= row + 1;
}

#define BTN_OK_X     (DLG_X + 24)
#define BTN_CANCEL_X (DLG_X + DLG_W - 24 - BTN_W)

static void dialog_close(void)
{
    redraw_all();
}

static unsigned char message(const char *title, const char *line1, const char *line2, unsigned char cancel)
{
#ifdef REU
#define MSG_B 7                                 /* a gombok kozepso sora */
    dialog(10, title);
    if (line1) put_text(DLG_X + 16, DLG_ROW + 3, line1, 0);
    if (line2) put_text(DLG_X + 16, DLG_ROW + 4, line2, 0);
#else
#define MSG_B 5
    dialog(8, title);
    if (line1) put_text(DLG_X + 16, DLG_ROW + 2, line1, 0);
    if (line2) put_text(DLG_X + 16, DLG_ROW + 3, line2, 0);
#endif
    button(BTN_OK_X, DLG_ROW + MSG_B, cancel == 2 ? S_SAVEB : S_OK);                       /* 2 : Save / No save a OK / Cancel helyett */
    if (cancel) button(BTN_CANCEL_X, DLG_ROW + MSG_B, cancel == 2 ? S_NOSAVEB : S_CANCEL);
    for (;;) {
        poll_mouse();
        key = read_key();
        if (key == CR || (key == 3 && !cancel) || on_button(BTN_OK_X, DLG_ROW + MSG_B)) { dialog_close(); return 1; }
        if (cancel && (key == 3 || on_button(BTN_CANCEL_X, DLG_ROW + MSG_B))) { dialog_close(); return 0; }
    }
}

static unsigned char translate(unsigned char k);
#ifdef REU
static unsigned char ask_text(const char *title, const char *label, char *buf, unsigned char max, unsigned char petscii);
#endif

#ifndef REU
#ifdef REU
#define AT_B 9                                  /* a gombok kozepso sora */
#else
#define AT_B 5
#endif
static unsigned char ask_text(const char *title, const char *label, char *buf, unsigned char max,
                              unsigned char petscii)
{
    char *shown = inputbuf;
    unsigned char len = (unsigned char)strlen(buf), c, first = 1;
    for (;;) {
        if (first) {
#ifdef REU
            dialog(12, title);
            put_text(DLG_X + 16, DLG_ROW + 3, label, 0);
            outline_box(DLG_ROW + 4, 3, DLG_X + 16, DLG_W - 32);
#else
            dialog(8, title);
            put_text(DLG_X + 16, DLG_ROW + 2, label, 0);
#endif
            button(BTN_OK_X, DLG_ROW + AT_B, S_OK);
            button(BTN_CANCEL_X, DLG_ROW + AT_B, S_CANCEL);
            first = 0;
        }
#ifdef REU
        clear_cells(DLG_ROW + 5, DLG_X + 24, DLG_W - 48);
#else
        clear_cells(DLG_ROW + 3, DLG_X + 8, DLG_W - 16);
        hline(DLG_ROW + 3, DLG_X + 16, DLG_W - 32, 7);
#endif
        if (petscii) petscii_to_text(shown, buf); else strcpy(shown, buf);
        strcat(shown, "|");
#ifdef REU
        put_text(DLG_X + 24, DLG_ROW + 5, shown, BOLD);
#else
        put_text(DLG_X + 16, DLG_ROW + 3, shown, BOLD);
#endif
        do {
            poll_mouse();
            key = read_key();
            if (on_button(BTN_OK_X, DLG_ROW + AT_B)) key = CR;
            if (on_button(BTN_CANCEL_X, DLG_ROW + AT_B)) key = 3;
        } while (!key);
        if (key == CR && len) { dialog_close(); return 1; }
        if (key == 3) { dialog_close(); return 0; }
        if (key == 0x14) { if (len) buf[--len] = 0; continue; }
        if (len >= max) continue;
#ifdef REU
        if (at12 && len >= 12 && key != '.' && !strchr(buf, '.')) continue;   /* lemezen kiterjesztes nelkul 12 jegy, a pont meg jon */
#endif
        if (petscii) {
            if (((key >= 0x20 && key <= 0x5A) || (key >= 0xC1 && key <= 0xDA))
                && key != ',' && key != ':' && key != '*' && key != '?' && key != '"' && key != '=') {
                buf[len++] = key;
            }
        } else if ((c = translate(key)) != 0) {
            buf[len++] = c;
        }
        buf[len] = 0;
    }
}
#endif

/* ------------------------------------------------------------------ */
/* Modifications du texte                                              */

static void refresh_after(unsigned first, unsigned char all)
{
#ifdef REU
    if (quiet) return;
#endif
    if (all) draw_lines(first, top + VISIBLE - 1);
    else draw_lines(relayout_from, relayout_last);
    place_cursor();
    draw_status();
}

#ifdef REU
static void reu_move(unsigned char fetch, void *mem, dpos ra, unsigned n);
#endif
/* Remplace [a, b) par n octets de src (src sous les E/S si from_io).
   Renvoie 0 si le document deborderait. */
static unsigned char replace(unsigned a, unsigned b, const unsigned char *src, unsigned n,
                             unsigned char from_io)
{
    unsigned char all;
    unsigned first;
    if (doclen - (b - a) + n > MAXDOC) { message(S_FULL, 0, 0, 0); return 0; }
#ifdef REU
    if (win_base + suf_len + (doclen - (b - a) + n) > suf_end) { message(S_FULL, 0, 0, 0); return 0; }
#endif
#ifdef REU
    jr_rem(a, b - a);
#endif
#ifdef REU
    fmove((unsigned)&text[a + n], (unsigned)&text[b], doclen - b);
#else
    memmove(&text[a + n], &text[b], doclen - b);
#endif
    if (from_io) io_hide();
    memcpy(&text[a], src, n);
    if (from_io) io_show();
    doclen = doclen - (b - a) + n;
    dirty = 1;
#ifdef REU
    ix_inv();
    jr_log(a, b - a, n);
#endif
    first = relayout(a, b, a + n, &all);
    refresh_after(first, all);
    return 1;
}

/* Position canonique : avant les marqueurs qui suivent un caractere. */
static unsigned canonical(unsigned p)
{
    while (p && IS_MARK(text[p - 1])) --p;
#ifdef REU
    if (p < doclen && IS_AL(text[p]) && (!p || text[p - 1] == CR)) ++p;      /* az igazitas-jel utan : a bekezdes elso helye */
#endif
    return p;
}

/* ------------------------------------------------------------------ */
/* Disque                                                              */


#ifdef REU
static void reu_move(unsigned char fetch, void *mem, dpos ra, unsigned n)
{
    unsigned k;
    while (n) {
        k = (unsigned)(0x10000UL - (ra & 0xFFFFUL));        /* 0 : banque entiere */
        if (!k || k > n) k = n;
        reu_c64 = (unsigned)mem;
        reu_addr[0] = (unsigned char)ra;
        reu_addr[1] = (unsigned char)(ra >> 8);
        reu_addr[2] = (unsigned char)(ra >> 16);
        reu_len = k;
        if (fetch) reu_fetch(); else reu_stash();
        mem = (char *)mem + k;
        ra += k;
        n -= k;
    }
}

/* A C64 RAM-ban (a ROM alatt levo bitmapben is) levo blokk mozgatasa a REU DMA-javal : a bloc-notesbe (suf_end) menti, onnan tolti vissza (az atfedes is jo).
   A <= 768 bajtos mozgatas a
   bloc-notesz vegen (suf_end + 0xD00) dolgozik, hogy nyomtatas kozben ne irja felul az ott tarolt ablakot. */
static void fmove(unsigned dst, unsigned src, unsigned n)
{
    dpos sc;
    sc = n > 768 ? suf_end : suf_end + 0xD00UL;
    reu_move(0, (void *)src, sc, n);                /* (a reu_stash a ROM-ot elrejti a DMA idejere : reu.s) */
    reu_move(1, (void *)dst, sc, n);
}

/* Journal de la sauvegarde rapide : dans le REU, apres les 4 Ko de bloc-notes de l'impression.
   Enregistrement : position (3), octets supprimes (2), octets inseres (2), puis les octets inseres.
   Les frappes qui se suivent prolongent le dernier enregistrement. */
#define JR_BASE jr_base
#define R_BASE  r_base                  /* octets supprimes (pour annuler) */

static void jr_hdr(void)
{
    static unsigned char h[7];
    h[0] = (unsigned char)jr_lp; h[1] = (unsigned char)(jr_lp >> 8); h[2] = (unsigned char)(jr_lp >> 16);
    h[3] = (unsigned char)jr_ld; h[4] = ((unsigned char)(jr_ld >> 8) & 0x3F) | jr_lf;
    h[5] = (unsigned char)jr_li; h[6] = (unsigned char)(jr_li >> 8);
    reu_move(0, h, JR_BASE + jr_last, 7);
}

static void jr_clear(void)
{
    jr_len = jb = rl = 0;
    jr_n = redo_n = 0;
}

/* Avant une modification : les octets supprimes vont dans la banque R (annuler). */
static void jr_rem(unsigned a, unsigned n)
{
    if (n && !jr_off && rl + n <= u_cap) reu_move(0, text + a, R_BASE + rl, n);
}

#pragma code-name (push, "OVERLAY14")
static void jr_log_(unsigned a, unsigned del, unsigned n)
{
    dpos g = win_base + a;
    unsigned char f = 0;
    if (jr_off || (!del && !n)) return;
    redo_n = 0;
    if (jr_blk) {                               /* operation en bloc (coller, supprimer une grande selection) */
        f = 0x80;
        if (jr_blk == 1) {
            if (jr_n && (jr_lf & 0x80)) {       /* la suite prolonge le dernier enregistrement, s'il est contigu */
                if (!n && !jr_li && g == jr_lp && jr_ld + del <= 0x3FFFu && rl + del <= u_cap) {
                    jr_ld += del;
                    rl += del;
                    jr_hdr();
                    return;
                }
                if (!del && n && jr_li + n <= 0xF000u && g == jr_lp + jr_li && jr_len + n <= u_cap) {
                    reu_move(0, text + a, JR_BASE + jr_len, n);
                    jr_len += n;
                    jr_li += n;
                    jr_hdr();
                    return;
                }
            }
            f |= 0x40;
        }
        jr_blk = 1;
    } else if (jr_n && !jr_ld && !(jr_lf & 0x80)) {
        if (!del && n && jr_li < 0xF000u && g == jr_lp + jr_li) {       /* frappe : on prolonge */
            if (jr_len + n > u_cap) { jr_ok = 0; jr_clear(); return; }
            reu_move(0, text + a, JR_BASE + jr_len, n);
            jr_len += n;
            jr_li += n;
            jr_hdr();
            return;
        }
        if (del == 1 && !n && jr_li && g + 1 == jr_lp + jr_li) {        /* retour arriere sur du texte tape */
            --jr_len;
            --jr_li;
            jr_hdr();
            return;
        }
    }
    if (jr_len + 7u + n > u_cap || rl + del > u_cap || jr_n >= l_max) { jr_ok = 0; jr_clear(); return; }
    jr_last = jr_len;
    reu_move(0, &jr_last, l_base + 3UL * jr_n, 3);              /* pile L : debut de chaque enregistrement */
    ++jr_n;
    jr_lp = g;
    jr_ld = del;
    jr_li = n;
    jr_lf = f;
    jr_hdr();
    if (n) reu_move(0, text + a, JR_BASE + jr_len + 7, n);
    jr_len += 7 + n;
    rl += del;
}
#pragma code-name (pop)
static void jr_log(unsigned a, unsigned del, unsigned n)
{
    unsigned char o = ovl_cur;
    ovl_load(14);
    jr_log_(a, del, n);
    if (o) ovl_load(o);
}

/* Taille du REU : la banque b renvoie sur la banque 0 quand b est la taille. Appele une fois, au demarrage : overlay 4. */
#pragma code-name (push, "OVERLAY9")
#pragma rodata-name (push, "OVERLAY9")
#ifdef CMDMODE
static unsigned char cmd_banks;                 /* parancs-mod : a REU merete (64 KB-os bankok, 0 : 256) a Upic levelebol */
#endif
static void reu_probe_size_(void)
{
#ifdef CMDMODE
    static dpos rsv;
#else
#define rsv 0UL
#endif
#ifndef CMDMODE
    static unsigned char probe, got;
#endif
    unsigned char b;
#ifdef CMDMODE
    b = cmd_banks;                              /* a probalgatas a kozos dokumentumba irna : a meret a Upic levelebol */
#else
    probe = 0x11;
    reu_move(0, &probe, 0UL, 1);
    for (b = 1; b; b <<= 1) {
        probe = 0x22;
        reu_move(0, &probe, (dpos)b << 16, 1);
        reu_move(1, &got, 0UL, 1);
        if (got == 0x22) break;
    }
#endif
    suf_end = b ? (dpos)b << 16 : 0x1000000UL;          /* taille du REU */
#ifdef CMDMODE
    suf_end -= REU_RB;                                  /* a Upic fenntartott bankjai nem a dokumente */
    reu_base = 4;
#endif
    /* Zone d'annulation en haut du REU : bloc-notes (4 Ko), journal, octets supprimes, pile L, pile refaire.
       REU de 2 Mo ou plus : 256 Ko de journal ; plus petit : 32 Ko. */
#ifdef CMDMODE
    /* 26e-U : >= 4 MB, a 2 MB clipboard (the Upic reserves the same) */
    rsv = suf_end >= 0x400000UL ? 0x1C0000UL : 0;
#endif
#ifdef CMDMODE
    if (suf_end >= 0x7C0000UL) {                /* 26e-U : >= 8 MB, a 2 MB journal too (the Upic reserves the same : $640000) */
        u_cap = 0x200000UL; l_max = 40000u; d_max = 4096u; suf_end -= 0x640000UL; rsv = 0;
        img_bank = 0;
        if (suf_end >= 0x980000UL) { suf_end -= 0x400000UL; img_bank = (unsigned char)((suf_end + 0x640000UL) >> 16); }     /* 16 MB : the images (4 MB) above the reserve (the Upic : the same) */
    } else
#endif
    if (suf_end >= 0x200000UL) { u_cap = 0x40000UL; l_max = 40000u; d_max = 4096u; suf_end -= 0xF0000UL + rsv; }
    else { u_cap = 0x4000UL; l_max = 2500u; d_max = 256u; suf_end -= 0x20000UL; }
    c_cap = u_cap + rsv;
    jr_base = suf_end + 0x1000UL;
    r_base = jr_base + u_cap;
    l_base = r_base + u_cap;
    d_base = l_base + 3UL * l_max;
    c_base = d_base + d_max;                    /* presse-papiers */
    ix_base = c_base + c_cap;                   /* sorszam-index (a fenntartott resz vegen) */
    ix_max = suf_end >= 0x200000UL && u_cap > 0x4000UL ? (unsigned)((suf_end + (u_cap == 0x200000UL ? 0x640000UL : 0xF0000UL + rsv) - ix_base) >> 3) : 0;
    if (!ix_max) ix_go = 0;
    CMDMARK(0x45);
#ifndef CMDMODE
#undef rsv
#endif
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void reu_probe_size(void) { ovl_load(9); CMDMARK(0x44); reu_probe_size_(); }

/* Entrees-sorties de fichier (canal 2 du disque, ou la SD) : sd_on choisit. */
static unsigned char sdk(unsigned char e) { if (e) sd_bad = e; return e; }
static unsigned char co2(void)                  /* a sikertelen OPEN a KERNAL tablajaban hagyja a fajlt : lezarjuk */
{
    unsigned char r = cbm_open(2, dev, 2, cmdname);
    if (r) cbm_close(2);
    return r;
}
static unsigned char fo_r(const char *name)     /* ouvre en lecture ; name : nom PETSCII (disque) */
{
    if (sd_on) return sdk(sd_open(1));
    strcpy(cmdname, name);
    strcat(cmdname, ",S,R");
    return co2();
}
static unsigned char fo_w(void)                 /* ouvre en ecriture (cmdname prepare par fit_check) */
{
    if (sd_on) return sdk(sd_open(0x0A));            /* FA_WRITE | FA_CREATE_ALWAYS : felulirja (0x04, FA_CREATE_NEW, letezo fajlnal hibat ad) */
    return co2();
}
static int fr(void *b, unsigned n)
{
    if (!sd_on) return cbm_read(2, b, n);
    SD_PTR = (unsigned)b;
    SD_LEN = n;
    n = sd_read();
    if (n && !SD_LEN) sd_bad = (unsigned char)n;      /* a fajl vege elotti rovid olvasas (kisebb fajl, mint a kert hossz) az Ultimatenel nem nulla allapotot ad : csak akkor hiba, ha semmit sem kaptunk */
    return SD_LEN;
}
static void fw(const void *b, unsigned n)
{
    if (!sd_on) { cbm_write(2, b, n); return; }
    SD_PTR = (unsigned)b;
    SD_LEN = n;
    sdk(sd_write());
}
static void fc(void) { if (sd_on) sdk(sd_close()); else cbm_close(2); }
/* Van-e formazas (stilusjel) a dokumentumban ? A first_mark csak az ablakbol mar kilepett / betoltott reszt tartja nyilvan, ezert az ablak szoveget is atnezzuk. */
static unsigned char has_fmt(void)
{
    unsigned i;
    if (first_mark != 0xFFFFFFFFUL) return 1;
    for (i = 0; i < doclen; ++i) if (IS_MARK(text[i])) return 1;
    return 0;
}


/* Ecrit sur le canal 2 n octets du REU a partir de ra, par morceaux de 256. */
static void write_reu(dpos ra, dpos n)
{
    unsigned k;
    while (n) {
        k = n > 256 ? 256 : (unsigned)n;
        reu_move(1, outbuf, ra, k);
        fw(outbuf, k);
        pg_add(k);
        ra += k;
        n -= k;
    }
}
#endif

static unsigned char disk_status(void)
{
    unsigned char n;
    int r;
    diskmsg[0] = 0;
#ifdef REU
    if (sd_on) { n = sd_bad; sd_bad = 0; utoa_simple(strcpy(diskmsg, "FILE ERROR ") + 11, n); return n; }       /* a kod az Ultimate (UCI) hibakodja */
#endif
    if (cbm_open(15, dev, 15, "")) { cbm_close(15); return 99; }
    r = cbm_read(15, diskmsg, 40);
    cbm_close(15);
    if (r <= 0) return 99;
    n = (unsigned char)r;
    while (n && (diskmsg[n - 1] == CR || diskmsg[n - 1] == '\n')) --n;
    diskmsg[n] = 0;
    return (unsigned char)((diskmsg[0] - '0') * 10 + diskmsg[1] - '0');
}

static void show_disk_error(void)
{
    char *shown = (char *)outbuf;             /* libre hors impression */
    petscii_to_text(shown, diskmsg);
    message(S_DISKERR, shown, 0, 0);
}

#ifdef REU
/* Repertoire : noms des fichiers SEQ (sous les E/S), blocs libres, taille du
   fichier "find" s'il existe deja. Blocs libres inconnus (pas de disque) : 0xFFFF. */
#ifdef RTF
static unsigned char doc_fmt;                   /* format du document : 0 Plume (.plm), 1 RTF, 2 texte */
static unsigned char rtxt, rtf_txt;
#ifdef CMDMODE
static unsigned char pf_last[4];               /* 26f-U : the Prefs record as plumeu.cfg holds it */
static unsigned char codes_room(void);
static dpos rtf_ra, rl_mem;                     /* 26f-U, the codes view : rtf_put into the REU here ; load_rtf_a reads from the REU here */
#endif
             /* lecture / ecriture en texte seul (rtxt : load_rtf, rtf_txt : rtf_body) */
static unsigned char sd_sel, fmt_sel, pk_btn, pk_save, pk_fm;   /* fichier : resultat du choix ; boutons du selecteur */
/* Le code RTF vit dans l'overlay 1 (une banque de la cartouche) : ces points d'entree le chargent d'abord. */
static void rtf_open(void);
static void txt_open(void);
static unsigned char rtf_write(char *name);
static unsigned char txt_write(char *name);
#ifdef CMDMODE
static void mb_raw(unsigned char fetch, void *mem, dpos ra, unsigned n);
#endif
#endif
/* A Plume sajat .bck kisero fajljat a valasztoban nem mutatjuk (PETSCII es ASCII nevre is jo: a kis- es nagybetu azonos). */
static unsigned char is_bck(const char *n)
{
    unsigned char l = (unsigned char)strlen(n);
    return l > 4 && n[l - 4] == '.' && (n[l - 3] & 0x5F) == 0x42 && (n[l - 2] & 0x5F) == 0x43 && (n[l - 1] & 0x5F) == 0x4B;
}
static unsigned blk_free, blk_old, fsize[MAXFILES];
static unsigned char fbck[MAXFILES];           /* a lista i. fajljanak van .bck-ja : csillag */
static unsigned char info_i;                    /* FTP-n a meretek hatterben, soronkent toltodnek : a kovetkezo sor */
extern unsigned char ovl_cur;
static void info_step(void);
/* Az SD-fajl, amely nem fer a dokumentum tenyleges helyere (a REU merete szerint), szurke, nem valaszthato.
   fgr[] : az rq_sizes_ szamolja a pontos bajtmeretbol (PLM : a fajl ; RTF : a fajl + 8 K ; egyeb szoveg : a fajl ketszerese + 8 K,
   mert az SD-fajl is a REU-ba kerul, mellette a atalakitott szoveg). */
static unsigned char fgr[MAXFILES];
static unsigned char fgrey(unsigned char i)
{
    return sd_pk && (fgr[i] || fsize[i] == 0xFFFD);
}

static void draw_size(unsigned char i)         /* a lista i. sorabol a meret (DIR / blokk / K, M, G ; ? : ismeretlen), jobbra igazitva */
{
    char *b = (char *)outbuf;
    if (fsize[i] == 0xFFFF) strcpy(b, "DIR");
    else if (fsize[i] >= 0xFFFC) strcpy(b, "?");
    else { b = utoa_simple(b, fsize[i] & 0x3FFF); if (sd_pk) *b++ = "KMG"[fsize[i] >> 14]; *b = 0; b = (char *)outbuf; }
    put_text(64 - text_width(b, 0), (unsigned char)(12 + i), b, 0);
}
static unsigned info_lx, info_ly;
extern unsigned char inp_latch, inp_clk;        /* gfx.s : az IRQ altal elkapott egergorgo (0x40 fel / 0x80 le) es a kattintasok (lenyomas-elek) szama */
static unsigned char info_clk;                  /* a lepes alatt elkapott, meg feldolgozatlan kattintasok */
#define INFO_IDLE 45                            /* ennyi jiffy (kb. 0,75 s) nyugalom kell az elso lepeshez (egy kattintas / billentyu ido), lepesek kozott INFO_GAP */
#define INFO_GAP  15
static unsigned char info_a2;
static void info_tick(void)                     /* ha semmi nem mozdult (egy sor 0,5-1 s) : a kovetkezo sor adatai ; a lepes alatti kattintas / gorgetes nem vesz el */
{
    unsigned char now = PEEK(0xA2);
    if (info_clk) { --info_clk; clicked = 1; return; }      /* a lepes alatti tovabbi kattintasok (dupla kattintas) : ciklusonkent egy */
    if (key || clicked || wheel || PEEK(198) || mouse_x != info_lx || mouse_y != info_ly) { info_lx = mouse_x; info_ly = mouse_y; info_a2 = now; }
    else if ((unsigned char)(now - info_a2) >= INFO_IDLE) {
        inp_latch = inp_clk = 0;
        info_step();
        mouse_info(&mi);
        mouse_x = mi.pos.x;
        mouse_y = (unsigned char)mi.pos.y;
        if (inp_clk) {                          /* kattintas(ok) a lepes alatt : most dolgozzuk fel (ha a gomb meg lenn van, a kovetkezo poll nem ismeri fel ujra) */
            clicked = 1;
            info_clk = (unsigned char)(inp_clk - 1);
            if ((mi.buttons & MOUSE_BTN_LEFT) || (joy_read() & 0x10)) last_buttons = 1;
        }
        if (inp_latch & 0xC0) { wheel = (inp_latch & 0x40) ? 4 : 8; wheel_n = 1; }
        info_a2 = (unsigned char)(PEEK(0xA2) - (INFO_IDLE - INFO_GAP));      /* a kovetkezo lepesig csak INFO_GAP nyugalom */
    }
}
/* A konyvtar olvasasakor latott .bck fajlok alapnevenek hash-e (korgyuru) : a csillaghoz nem kell fajlonkent megnyitni / lemezen szurt konyvtarat kerni. */
#define NBH 48
static unsigned bckh[NBH];
static unsigned char bhn, bhi;
static unsigned bck_hash(const char *n, unsigned char first)     /* az alapnev : az elso (lemez) vagy az utolso (SD) pontig ; kis- es nagybetu egyenlo */
{
    unsigned h = 0;
    const char *e = first ? strchr(n, '.') : strrchr(n, '.');
    if (!e) e = n + strlen(n);
    for (; n < e; ++n) h = h * 31 + (*n | 0x20);
    return h ? h : 1;
}
static void bck_note(const char *n, unsigned char first)
{
    bckh[bhi] = bck_hash(n, first);
    if (++bhi == NBH) bhi = 0;
    if (bhn < NBH) ++bhn;
}
static unsigned char nfiles, fmore;
static unsigned fpage;                          /* a lista elejen atugrott bejegyzesek szama (gorgo: 1-gyel, nyil: egy oldallal) */

/* Page fpage de MAXFILES noms ; fmore : il y en a d'autres apres. */
#pragma code-name (push, "OVERLAY14")
#pragma rodata-name (push, "OVERLAY14")
static const char s1571[] = "1571", su0m1[] = "U0>M1";
/* Van-e egyseg (dev) : 0 van. LISTEN / UNLISTEN (ST bit 7) : nelkule a hibacsatorna olvasasa (TALK) a KERNAL-ban orokre var.
   "73,CBM DOS V3.x 1571" (az elso parancs elott) : egy most bekapcsolt 1571 egy C64-en 1541 modban van (a lemez egyik oldala) :
   ketoldalas mod ; csak az 1571-nek (az U0> masnak egysegszam-valtas). Az elso parancs (pl. a "$") torli a 73-at : ez elotte fut. */
static unsigned char dev_try_(void)
{
    POKE(0x90, 0);
    cbm_k_listen(dev);
    cbm_k_unlsn();
    if (PEEK(0x90) & 0x80) return 1;
    if (disk_status() == 73 && !memcmp(diskmsg + 16, s1571, 4)) { cbm_open(15, dev, 15, su0m1); cbm_close(15); }
    return 0;
}
static void scan_dir_(const char *find)
{
    struct cbm_dirent e;
    unsigned char r;
    unsigned tot = 0, skip = fpage;
    nfiles = fmore = 0;
    bhn = bhi = 0;
    blk_free = 0xFFFF;
    blk_old = 0;
    if (dev_try_()) return;
    if (cbm_opendir(1, dev)) { cbm_closedir(1); return; }      /* a sikertelen OPEN (nincs egyseg) a KERNAL tablajaban hagyja : utana az 1-es mar "FILE OPEN" */
    for (;;) {
        r = cbm_readdir(1, &e);
        if (r == 2) { blk_free = e.size; break; }
        if (r) break;
        if (e.type != CBM_T_SEQ) continue;
        if (find && !strcmp(e.name, find)) blk_old = e.size;
        if (pk_btn && is_bck(e.name)) { bck_note(e.name, 1); continue; }    /* csak a Plume valasztojaban (Open / Save as) */
        if (tot >= skip && nfiles < MAXFILES) { fsize[nfiles] = e.size; io_hide(); strcpy(names[nfiles++], e.name); io_show(); }
        ++tot;
    }
    cbm_closedir(1);
    fmore = tot > skip + nfiles;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "CODE")
static unsigned char dev_try_(void);
static void scan_dir(const char *find) { unsigned char o = ovl_cur; ovl_load(14); scan_dir_(find); if (o) ovl_load(o); }
#pragma code-name (pop)

#pragma code-name (push, "OVERLAY7")
#pragma rodata-name (push, "OVERLAY7")
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY9")
#pragma rodata-name (push, "OVERLAY9")
#ifndef CMDMODE                                 /* (command mode : the Upic keeps the line index, not the classic) */
/* A (pos, line, st) allapotot egy darab szoveggel (max. 480 bajt a dokumentumbol) elorevisszuk teljes sorokkal:
   amig pos >= limit, vagy a darab el nem fogy (a darab vegen 300 bajtnyi biztonsagi sav marad, hogy a sorok egeszben
   legyenek benne). rec: ellenorzo pontok rogzitese 2 KB-onkent. */
static void ix_adv(dpos *pp, dpos *pl, unsigned char *ps, dpos limit, unsigned char rec)
{
    dpos pos = *pp, line = *pl, N = win_base + doclen + suf_len, e[2];
    unsigned n, p = 0;
    unsigned char st = *ps;
    if (pos >= N) { *pp = limit; return; }
    n = N - pos > 480 ? 480 : (unsigned)(N - pos);
    doc_read(outbuf, pos, n);
    nl_base = (unsigned)outbuf;
    nl_len = n;
    for (;;) {
        if (pos + p >= limit) break;
        if (n - p < 300 && pos + n < N) break;
        if (rec && ix_n < ix_max && pos + p >= ((dpos)ix_n << 11)) {
            e[0] = pos + p;
            e[1] = line | ((dpos)st << 24);
            reu_move(0, e, ix_base + ((dpos)ix_n << 3), 8);
            ++ix_n;
        }
        nl_pos = p;
        nl_style = st;
        p = next_line_buf();
        st = nl_style;
        ++line;
    }
    *pp = pos + p;
    *pl = line;
    *ps = st;
}

/* Egy ellenorzo pont (k. bejegyzes) betoltese. */
static void ix_get(unsigned k, dpos *pos, dpos *line, unsigned char *st)
{
    dpos e[2];
    reu_move(1, e, ix_base + ((dpos)k << 3), 8);
    *pos = e[0];
    *line = e[1] & 0xFFFFFFUL;
    *st = (unsigned char)(e[1] >> 24);
}

/* Hatterben, ures jaratban: (1) az ablak elotti sorok szamat pontossa teszi, ha az index mar eleri az ablakot;
   (2) tovabbepiti az indexet a dokumentum vegeig. Egy hivas kb. 200 karaktert dolgoz fel. */
static void ix_tick_(void)
{
    dpos pos, line, N = win_base + doclen + suf_len;
    unsigned char st;
    unsigned k = (unsigned)(win_base >> 11);
    if (!ix_max) { ix_go = 0; return; }
    if (!lines_exact && k < ix_n) {                     /* az index eleri az ablak elejet : a sorszam pontos lehet */
        pos = 0; line = 0; st = 0;
        if (k) {
            ix_get(k, &pos, &line, &st);
            if (pos > win_base) ix_get(k - 1, &pos, &line, &st);
        }
        while (pos < win_base) ix_adv(&pos, &line, &st, win_base, 0);
        if (pos == win_base) { lines_before = line; lines_exact = 1; shown_dirty = 255; draw_status(); }
        else ix_go = 0;                                 /* (nem lehetseges) nem probaljuk ujra */
        return;
    }
    if (!ix_st) {
        ix_pos = ix_line = 0; ix_sty = 0;
        if (ix_n) ix_get(ix_n - 1, &ix_pos, &ix_line, &ix_sty);
        ix_st = 1;
    }
    if (ix_pos >= N) {                                  /* az index kesz : az osszes sor szama */
        outbuf[0] = CR;
        if (N) doc_read(outbuf, N - 1, 1);              /* (ures dokumentum : 1 sor) */
        ix_tot = ix_line + (outbuf[0] == CR);           /* a vegi CR utan meg egy ures sor van */
        shown_dirty = 255;
        draw_status();
        ix_go = 0;
        return;
    }
    if (ix_n >= ix_max) { ix_go = 0; return; }
    ix_adv(&ix_pos, &ix_line, &ix_sty, N, 1);
}
#endif
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY7")
#pragma rodata-name (push, "OVERLAY7")
#endif
static unsigned char sd_scan_(unsigned char cap);
static void pk_defname_(void);
#define PKNAME ((char *)0xC4F0)         /* a Save as nev : 129 bajt a sorok tablazata utan (SD-nev 127 bajtig) */
#define PKMAX  122                       /* SD-n a nev legfeljebb ennyi jegy (a file_commit_ 60 bajtig alakitja az SD-nevet) */
static unsigned char fgrey(unsigned char i);
static void lp_tail(char *d);
static unsigned char lp_isroot(void);
#pragma code-name (pop)
#pragma rodata-name (pop)
#pragma code-name (push, "OVERLAY18")
#pragma rodata-name (push, "OVERLAY18")
/* ---- Save as : a nev (PKNAME, PETSCII, mint az ask_text puffere) a cim mellett szerkesztheto ; a kiterjesztes a formatum-gombokat allitja ---- */
#define EDN(n) pk_ ## n
#define ED_ST 0x02EA                    /* a Save as nevmezo szerkesztojenek allapota ($02EA-$02EF) */
#include "lined.h"
#undef EDN
#undef ED_ST
#ifdef CMDMODE                                  /* 26f-U : a fourth format, Markdown */
#define FMT_LB ((char *)outbuf + 476)          /* (the button's name : out of the overlay, button_w loads another) */
#define NFMT 4
#define FMT_DX 40
#define FMT_W 32
#else
#define NFMT 3
#define FMT_DX 56
#define FMT_W 48
#define FMT_LB ((char *)outbuf + 476)
#endif
#ifdef CMDMODE
#define FEXT_INIT { "PLM", "RTF", "TXT", "MD" }
#else
#define FEXT_INIT { "PLM", "RTF", "TXT" }
#endif
static const char fext18[NFMT][4] = FEXT_INIT;      /* (in each overlay that uses it : OVERLAY18 here, 8, 9) */
static unsigned char pk_xf(void);
static void pk_btns(void)
{
    unsigned char k;
    for (k = 0; k < NFMT; ++k) { strcpy(FMT_LB, fext18[k]); button_w(136 + FMT_DX * k, 7, FMT_W, FMT_LB, pk_fm == k); }
}
static void pk_name(void)
{
    pk_show(PKNAME, 4, 120, 168, 1, 1);
    hline(4, 120, 168, 7);
}
/* a nev .plm / .rtf / .txt (/ .md) vegzodese a formatum-gombot allitja (a kis- es nagybetu, PETSCII es ASCII is azonos) ; X : a vegzodes indexe, NFMT : nincs */
static unsigned char pk_xf(void)
{
    char *e = strrchr(PKNAME, '.');
    unsigned char k, i;
    if (e)
        for (k = 0; k < NFMT; ++k) {
            for (i = 0; fext18[k][i] && e[1 + i] && !((e[1 + i] ^ fext18[k][i]) & 0x5F); ++i) ;
            if (!fext18[k][i] && !e[1 + i]) return k;
        }
    return NFMT;
}
static void pk_ext(void)
{
    unsigned char f = pk_xf();
    if (f < NFMT && f != pk_fm) { pk_fm = f; pk_btns(); }
}
/* a formatum-gomb megnyomasa utan : a nev ismert vegzodese (.plm / .rtf / .txt) az uj formatumra ; mas vegzodes marad */
static void pk_sync(void)
{
    if (pk_xf() < NFMT) strcpy(strrchr(PKNAME, '.') + 1, fext18[pk_fm]);
}
/* egy billentyu a nevmezobe ; 1, ha felhasznaltuk */
static unsigned char pk_key(unsigned char k)
{
    unsigned char ch = 0;
#ifdef CMDMODE
    if (k == 0xE4 && (!sd_pk || (*(unsigned char *)0x02EA && (unsigned char)(PKNAME[*(unsigned char *)0x02EA - 1] - '0') < 10))) k = '0';     /* 26f-U : the 0 key : 0 after a digit */
#endif
    if (sd_pk && (ch = translate(k)) >= 128 && ch < 181) ;                        /* ekezetes betu (C= + betu) : az SD-n UTF-8 nevkent mentodik */
    else if (ch = 0, ((k >= 0x20 && k <= 0x5A) || (k >= 0xC1 && k <= 0xDA)) && !strchr(",:*?\"=", k) && (sd_pk || strlen(PKNAME) < 12 || k == '.' || strchr(PKNAME, '.'))) ch = k;
    if (!pk_edit(PKNAME, sd_pk ? PKMAX : 16, k, ch)) return 0;
    pk_ext();
    pk_name();
    return 1;
}
/* a kijelolt fajl neve a nevmezobe (a hosszu, ~-vel rovidített nevek nem) */
static void pk_pick(unsigned char i)
{
    if (fsize[i] == 0xFFFF || fsize[i] == 0xFFFD) return;
    io_hide();
    if (!strchr(names[i], '~')) strcpy(PKNAME, names[i]);
    io_show();
    *(unsigned char *)0x02EA = (unsigned char)strlen(PKNAME);        /* a kurzor a nev vegere */
    pk_ext();
    pk_name();
}
/* Liste des fichiers en deux colonnes + blocs libres. Renvoie l'index choisi,
   254 pour "Nouveau..." (si newbtn), 255 si annule. */
#define RQ_X 16                         /* fajlvalaszto: x, szelesseg (288 kepont), 3. sortol a 20 soros keret */
#define RQ_W 288
static const unsigned char arrow_up[8] = { 0x18, 0x3C, 0x7E, 0x18, 0x18, 0x18, 0x18, 0x18 };

static void arrow_draw(unsigned char row, unsigned char up)
{
    unsigned char k;
    for (k = 0; k < 8; ++k) bm_or(ROWBASE(row) + RQ_X + RQ_W - 24 + k, arrow_up[up ? k : 7 - k]);
}

/* A lista kijelolt sora : elkulonulo (a lap szineinek megfordito) hatter. */
/* A .bck-t jelzo csillag: lila (a PlumE E-je), a sor hatterevel ; on = 0 : ki is rajzolja. */
static void star_col(unsigned char i, unsigned char on)
{
    if (!pk_btn || !fbck[i]) return;
    color_cells((unsigned char)(12 + i), 4, 1, (unsigned char)((accent[theme_no] << 4) | (col[on] & 15)));
    if (!on) put_text(32, (unsigned char)(12 + i), "*", 0);
}
static void fhl(unsigned char i, unsigned char on)
{
    color_cells((unsigned char)(12 + i), 4, 31, on ? COL_BAR : COL_PAGE);
    star_col(i, on);
}

static unsigned char pick_file_(const char *title, unsigned char newbtn)
{
    unsigned char i, sel, cur = 0;
    char *shown = inputbuf, *b = (char *)outbuf;
    {
        sel = 255;
        *(unsigned char *)0x02F7 = 255;                 /* nincs elozo kattintas */
        if (newbtn) {
            if (*(unsigned char *)0x02EC) { *(unsigned char *)0x02EC = 0; pk_sync(); }      /* a formatum-gombot most nyomtak meg */
            pk_name();
        }
        outline_box(10, 9, 24, 272);            /* a lista: fejlec-sor (utvonal / szabad blokk) + a bejegyzesek */
#ifdef REU
        menu_font(1);                           /* a lista (nevek, meretek, nevmezo) mindig a kis betuvel ; a gombok a beallitott betuvel maradnak */
#endif
        if (!sd_pk) {                           /* az SD utvonalat (lp_tail) a pick_run keszitette elo az outbuf-ba */
            if (blk_free == 0xFFFF) { strcpy(b, S_NODISK); utoa_simple(b + sizeof(S_NODISK) - 1, dev); }
            else strcpy(utoa_simple(b, blk_free), S_BLKFREE);
        }
        put_text(32, 11, b, BOLD);
        for (i = 0; i < nfiles; ++i) {          /* meret jobbra igazitva (DIR / blokk / K), aztan a nev */
            draw_size(i);
            io_hide();
            strcpy(shown, names[i]);
            io_show();
            petscii_to_text(shown, shown);
            put_text(72, (unsigned char)(12 + i), shown, 0);
            if (fgrey(i)) color_cells((unsigned char)(12 + i), 4, 31, (unsigned char)((dark_tone[theme_no] << 4) | (COL_PAGE & 15)));   /* szurke: nem valaszthato */
            star_col(i, 0);
        }
        if (fpage) arrow_draw(12, 1);
        if (fmore) arrow_draw((unsigned char)(11 + MAXFILES), 0);
        if (nfiles && !fgrey(0)) fhl(0, 1);
        while (sel == 255) {
            poll_mouse();
            if (newbtn) pk_blink(4);
            key = read_key();
            if (info_i < nfiles || info_clk) info_tick();   /* FTP : a meretek sorrol sorra, amig nem nyulsz hozza */
            if (key == 3 || on_button(RQ_X + RQ_W - 24 - BTN_W, 20)) break;
            if (key == 0x11 || key == 0x91) {                   /* nyilak : a kijeloles lep (a lista vegen lapoz) */
                i = key == 0x11 ? cur + 1 : cur - 1;
                if (i < nfiles) {
                    if (!fgrey(i) || fsize[i] == 0xFFFD) { fhl(cur, 0); cur = i; fhl(i, 1); if (newbtn) pk_pick(i); }
                    key = 0;
                }
            }
            if (!newbtn && (key == ' ' || key == CR || on_button(RQ_X + 24, 20)) && nfiles && (!fgrey(cur) || fsize[cur] == 0xFFFD)) sel = cur;
            if (newbtn) {                                       /* mentes : a Save mindig a nevmezo szerint, az aktualis mappaba ment */
                if ((key == CR || on_button(RQ_X + 24, 20)) && PKNAME[0]) sel = 254;
                else if (key == 9 && nfiles && fsize[cur] == 0xFFFF) sel = cur;         /* Tab : a kijelolt mappaba (a .. a szulomappaba) */
                else pk_key(key);
            }
            if (pk_btn && clicked && mouse_y / 8 >= 6 && mouse_y / 8 <= 8) {
                if (sd_ok && mouse_x >= 24 && mouse_x < 72) sel = 249;
                else if (sd_ok && mouse_x >= 80 && mouse_x < 128) sel = 248;
                else if (pk_save && mouse_x >= 136 && mouse_x < 136 + FMT_DX * NFMT && (mouse_x - 136) % FMT_DX < FMT_W) {     /* PLM / RTF / TXT : csak a gombok es a nev frissul, a mappat nem olvassuk ujra */
                    pk_fm = (unsigned char)((mouse_x - 136) / FMT_DX);
                    pk_btns();
                    pk_sync();
                    pk_name();
                }
            }
            if (clicked && mouse_y / 8 >= 12 && mouse_y / 8 < 12 + MAXFILES) {
                i = (unsigned char)(mouse_y / 8 - 12);
                if (mouse_x >= RQ_X + RQ_W - 32 && (i == 0 || i == MAXFILES - 1) && (fpage || fmore)) {
                    key = i ? 0x11 : 0x91;      /* fleche cliquee : page suivante / precedente */
                } else if (i < nfiles && (!fgrey(i) || fsize[i] == 0xFFFD)) {      /* egy kattintas kijelol (szurke hatter), a kijelolt sor ujra kattintva, vagy az Open gomb megnyitja */
                    if (i == cur && i == *(unsigned char *)0x02F7 && (unsigned char)(PEEK(0xA2) - *(unsigned char *)0x02F6) < 40)     /* dupla kattintas (kb. 0,6 s-on belul ugyanarra a sorra) : megnyitas / mentes / belepes */
                        sel = newbtn && fsize[i] != 0xFFFF ? 254 : i;                  /* mentesnel: a fajl neve a nevmezoben, a mappa megnyilik */
                    else if (i != cur) { fhl(cur, 0); cur = i; fhl(i, 1); if (newbtn) pk_pick(i); }
                    *(unsigned char *)0x02F6 = PEEK(0xA2);
                    *(unsigned char *)0x02F7 = i;
                }
            }
            if ((key == 0x11 && fmore) || (key == 0x91 && fpage)) { sel = 253; }
            if (wheel) {                        /* egergorgo: a lista egy bejegyzesenkent (gyors forgatasra tobbel) mozog */
                if (wheel == 4) fpage = fpage > wheel_n ? fpage - wheel_n : 0;
                else if (fmore) fpage += wheel_n;
                wheel = wheel_n = 0;
                POKE(198, 0);                   /* a gorgo impulzusai billentyunek latszanak : a puffer urites */
                joy_hold = 6;
                sel = 252;
            }
        }
        if (sel < nfiles) { fhl(cur, 0); fhl(sel, 1); }     /* a valasztott sor kiemelve marad, amig betolt */
        if (sel == 253) fpage = key == 0x11 ? fpage + MAXFILES : (fpage > MAXFILES ? fpage - MAXFILES : 0);
#ifdef REU
        menu_font(0);
#endif
        return sel;                             /* 252 / 253 : a hivo ujraolvassa a listat */
    }
}
#pragma code-name (pop)
#pragma rodata-name (pop)
#pragma code-name (push, "OVERLAY7")
#pragma rodata-name (push, "OVERLAY7")
/* a nev alapertelmezese : a dokumentum neve (az SD-n a teljes nyers nev, ha belefer) */
static void pk_defname_(void)
{
    PKNAME[0] = 0;
    *(unsigned char *)0x02EB = 0;                       /* az ablak eleje */
    *(unsigned char *)0x02EC = 0;                       /* a formatum-gomb jelzo */
    if (filename[0]) {
        if (!sd_on) strcpy(PKNAME, filename);
        else {
            sd_conv(PKNAME, (unsigned char *)SD_NAME, 127);      /* a teljes nev (127 bajtig) ; egy 127 bajtos nev PETSCII-ben legfeljebb 127 jegy */
        }
    }
    *(unsigned char *)0x02EA = (unsigned char)strlen(PKNAME);    /* a kurzor a nev vegere */
}

/* ---- Fajlvalaszto a SD-kartyan (UCI) ---- */
/* SD-nev (ASCII / UTF-8) -> PETSCII megjelenitesre, legfeljebb n jel (d: n+1 bajt) ; ha hosszabb, kozepen "~"-vel rovidul (a kiterjesztes lathato marad). */
#define sd_tmp ((char *)0xC571)                 /* atmeneti nev, 128 bajt (a PKNAME utan, az SD-modul elott) */
/* Ketbajtos UTF-8 jel (vezeto a, folytato b) belso betukodja ; ? ha a betutipusban nincs. Latin-1 kiegeszites (U+00C0..FF), ő ű Ő Ű, « » ° */
static const unsigned char lat1[64] = {
    143, 169, 144, 63, 63, 167, 165, 145, 147, 146, 148, 149, 63, 171, 150, 151, 63, 63, 63, 173, 152, 63, 180, 63,
    166, 153, 175, 154, 155, 63, 63, 63, 128, 168, 129, 63, 130, 164, 162, 131, 133, 132, 134, 135, 63, 170, 136, 137,
    63, 63, 63, 172, 138, 63, 139, 63, 163, 140, 174, 141, 142, 63, 63, 63
};
static unsigned char u2c(unsigned char a, unsigned char b)
{
    if (a == 0xC3) return lat1[b & 0x3F];
    if (a == 0xC5) return b == 0x90 ? 177 : b == 0x91 ? 176 : b == 0xB0 ? 179 : b == 0xB1 ? 178 : '?';
    if (a == 0xC2) return b == 0xAB ? 158 : b == 0xBB ? 159 : b == 0xB0 ? 160 : '?';
    return '?';
}
/* Szetbontott (NFD) ekezet : alapbetu + kombinalo jel (U+0300..) -> a belso betukod (0 : nincs ilyen) ; a Mac igy tarolja az ekezetes fajlneveket */
static unsigned char nfd_c(unsigned char b, unsigned char m)
{
    unsigned char l = b | 0x20, k, cp;
    if (m == 0x8B) { if (l == 'o') return (b & 0x20) ? 176 : 177; if (l == 'u') return (b & 0x20) ? 178 : 179; return 0; }      /* ő ű */
    k = m == 0xA7 ? 6 : (m >= 0x80 && m <= 0x83) ? m - 0x80 : m == 0x88 ? 4 : m == 0x8A ? 5 : 9;      /* grave, acute, circumflex, tilde, diaeresis, ring, cedilla */
    if (k == 9) return 0;
    if (l == 'a') { if (k > 5) return 0; cp = 0xE0 + k; }
    else if (l == 'c') { if (k != 6) return 0; cp = 0xE7; }
    else if (l == 'e' || l == 'i') { if (k == 3 || k > 4) return 0; cp = (l == 'e' ? 0xE8 : 0xEC) + (k == 4 ? 3 : k); }
    else if (l == 'n') { if (k != 3) return 0; cp = 0xF1; }
    else if (l == 'o') { if (k > 4) return 0; cp = 0xF2 + k; }
    else if (l == 'u') { if (k == 3 || k > 4) return 0; cp = 0xF9 + (k == 4 ? 3 : k); }
    else if (l == 'y') { if (k == 1) cp = 0xFD; else if (k == 4 && (b & 0x20)) cp = 0xFF; else return 0; }
    else return 0;
    if (!(b & 0x20) && l != 'y') cp -= 0x20;
    return lat1[cp & 0x3F];
}
static unsigned char cv_c(const unsigned char **pp)     /* a kovetkezo jel belso betukodja (0 : vege) ; az UTF-8 folytatobajtok kimaradnak */
{
    const unsigned char *s = *pp;
    unsigned char c;
    for (;;) {
        c = *s++;
        if (!c) { *pp = s - 1; return 0; }
        if ((c == 0xCC || c == 0xCD) && (*s & 0xC0) == 0x80) { ++s; continue; }      /* kombinalo jel (az alapbetuvel mar osszevontuk, vagy nincs ilyen betu) */
        if (c >= 0xC2 && c < 0xE0 && (*s & 0xC0) == 0x80) c = u2c(c, *s++);      /* ketbajtos UTF-8 : belso betukod */
        else if (c >= 0x80 && c < 0xC0) continue;            /* UTF-8 folytatobajt */
        else if ((c | 0x20) >= 'a' && (c | 0x20) <= 'z' && *s == 0xCC && nfd_c(c, s[1])) { c = nfd_c(c, s[1]); s += 2; }      /* alapbetu + kombinalo jel */
        else if (c >= 'a' && c <= 'z') c -= 0x20;
        else if (c >= 'A' && c <= 'Z') c += 0x80;
        else if (c >= 0xC0) c = '?';
        *pp = s;
        return c;
    }
}
/* d : n+1 bajt ; atmeneti puffer nelkul (ketszer olvassa a nevet : eloszor a hosszat) */
static void sd_conv(char *d, const unsigned char *s, unsigned char n)
{
    const unsigned char *p = s;
    unsigned char len = 0, i, h, t;
    while (cv_c(&p) && len < 254) ++len;
    p = s;
    if (len <= n) {
        for (i = 0; i < len; ++i) d[i] = (char)cv_c(&p);
        d[len] = 0;
        return;
    }
    h = (unsigned char)((n - 1) / 2);
    t = (unsigned char)(n - 1 - h);
    for (i = 0; i < h; ++i) d[i] = (char)cv_c(&p);
    d[h] = '~';
    for (i = (unsigned char)(len - t - h); i; --i) cv_c(&p);
    for (i = 0; i < t; ++i) d[h + 1 + i] = (char)cv_c(&p);
    d[h + 1 + t] = 0;
}

/* A fpage. oldal: names[] / fsize[] (0xFFFF: konyvtar). cap: ennek az indexnek a nyers neve SD_NAME-be, attributuma SD_ATT-be.
   Vissza: 0, ha a konyvtar nem olvashato. */
static unsigned char sd_scan_(unsigned char cap)
{
    unsigned tot = 0, skip = fpage;
    unsigned char r, c, hf = 0, ab = 0, root;
    nfiles = 0;
    bhn = bhi = 0;
    fmore = 0;
    r = sd_dirbeg();
    if (r > 1) return 0;                        /* 1 : ures konyvtar (01,DIRECTORY EMPTY) */
    root = lp_isroot();
    if (!root) {                                /* ".." : fel */
        if (!skip) {
            io_hide();
            strcpy(names[0], "..");
            io_show();
            fsize[0] = 0xFFFF;
            if (cap == 0) { strcpy(sd_cand, ".."); sd_ca = 0x10; }
            nfiles = 1;
        }
        ++tot;
    }
    while (!r && !sd_dirnext()) {
        if (!stricmp((char *)SD_ENT + 1, "ftp")) hf = 1;
        if (is_bck((char *)SD_ENT + 1)) { bck_note((char *)SD_ENT + 1, 0); continue; }
        if (tot >= skip && nfiles < MAXFILES) {
            io_hide();
            sd_conv(names[nfiles], SD_ENT + 1, 40);
            c = (unsigned char)strlen((char *)SD_ENT + 1);
            strcpy(rawn[nfiles], (char *)SD_ENT + 1);
            io_show();
            fsize[nfiles] = (SD_ENT[0] & 0x10) ? 0xFFFF : 0;
            if (c > 126) fsize[nfiles] = 0xFFFD;      /* az Ultimate a listaban 127 bajtnal levagja a neveket : a teljes nev nem ismert, a fajl nem nyithato meg (szurke, kattintasra uzenet) */
            if (nfiles == cap) { strncpy(sd_cand, (char *)SD_ENT + 1, 127); sd_cand[127] = 0; sd_ca = SD_ENT[0]; }
            ++nfiles;
        }
        ++tot;
        if (tot > skip + MAXFILES) { fmore = ab = 1; break; }        /* van meg az oldal utan : a tobbit nem olvassuk */
        if (cap != 255 && nfiles > cap) { ab = 1; break; }           /* a kijelolt bejegyzes megvan */
    }
    if (ab) sd_abort();
    if (root && !hf && !ab) {                   /* a gyokerben az /ftp/ (bemountolt FTP-szerverek) nincs a listaban, de belepni lehet */
        if (tot >= skip && nfiles < MAXFILES) {
            io_hide();
            strcpy(names[nfiles], "ftp");
            io_show();
            fsize[nfiles] = 0xFFFF;
            if (nfiles == cap) { strcpy(sd_cand, "ftp"); sd_ca = 0x10; }
            ++nfiles;
        }
        ++tot;
    }
    if (!ab) fmore = tot > skip + nfiles;
    return 1;
}

/* ---- A hosszu SD-utvonal (legfeljebb 255 karakter) az I/O alatti RAM-ban (LPATH). Az SD_PATH (64 bajt) a tukre, ha elfer benne
   (a modul ilyenkor minden muvelet elott magatol belep a mappaba) ; ha nem, mappankent lepunk be (relativ CHANGE_DIR),
   es az Ultimate munkamappajara tamaszkodunk (SD_PATH ures). ---- */
#define LPATH    ((char *)0xDBC2)
#define LPATH_SV ((char *)0xDCC2)
static void lp_sync(void)
{
    unsigned char c, i, j;
    io_hide();
    if (strlen(LPATH) <= 63) { strcpy(SD_PATH, LPATH); io_show(); return; }
    io_show();
    SD_PATH[0] = '/';
    SD_PATH[1] = 0;
    sd_chdir();
    for (i = 1;;) {
        io_hide();
        for (j = 0; (c = (unsigned char)LPATH[i]) != 0 && c != '/'; ++i) { SD_PATH[j] = (char)c; ++j; }     /* (nem SD_PATH[j++] : cc65 hiba) */
        SD_PATH[j] = 0;
        if (c) ++i;
        io_show();
        if (!j) break;
        sd_chdir();
        if (!c) break;
    }
    SD_PATH[0] = 0;
}
static unsigned char lp_isroot(void)
{
    unsigned char r;
    io_hide();
    r = LPATH[1] == 0;
    io_show();
    return r;
}
/* "mappa" belepes (sd_cand) / ".." kilepes */
static void sd_enter(void)
{
    char *e;
    io_hide();
    if (!strcmp(sd_cand, "..")) {
        e = strrchr(LPATH, '/');
        if (e == LPATH) LPATH[1] = 0; else if (e) *e = 0;
    } else {
        e = LPATH + strlen(LPATH);
        if ((unsigned)(e - LPATH) + strlen(sd_cand) > 253) { io_show(); return; }
        if (LPATH[1]) *e++ = '/';
        strcpy(e, sd_cand);
    }
    io_show();
    lp_sync();
}
/* A fejlec: az utvonal vege (hosszu utvonalnal ~-vel kezdve) ; a nevek az sd_conv-vel (UTF-8 ekezetek belso betukodra). */
static void lp_tail(char *d)
{
    unsigned n;
    io_hide();
    n = strlen(LPATH);
    sd_conv(d, (unsigned char *)(n > 40 ? LPATH + n - 39 : LPATH), 63);
    io_show();
    petscii_to_text(d, d);
    if (n > 40) { memmove(d + 1, d, strlen(d) + 1); d[0] = '~'; }
}
/* Fajlvalaszto, lemez es SD egyutt. save: formatum-kapcsolok es "Uj..." gomb.
   Vissza: 0 megszakitva (az SD utvonal visszaall), 1 meglevo fajl, 2 uj nev. Eredmeny: sd_sel (hely), fmt_sel (formatum),
   filename (megjeleno nev, PETSCII), SD-n SD_NAME (nyers nev). */
/* A fajlvalaszto lepesei (a vezerlest a programban levo choose() vegzi, mert a valaszto es a jovahagyas kulon overlayekben van). */
static unsigned char rq_scan_(void)
{
    if (sd_pk) return sd_scan_(255);
    scan_dir(0);
    return 1;
}
/* Egy bejegyzes kivalasztasa. Vissza: 1 fajl (a megjeleno nev az outbuf+64-ben), 2 mappa (belepett), 3 tul hosszu nev. */
static unsigned char rq_sel_(unsigned char sel)
{
    char *buf = (char *)outbuf + 64;
    if (sd_pk) {
        sd_scan_(sel);
        if (fsize[sel] == 0xFFFD) return 3;         /* 126 bajtnal hosszabb nev (az Ultimate levagta) : nem nyithato meg */
        if (sd_ca & 0x10) { sd_enter(); fpage = 0; return 2; }
        sd_conv(buf, (unsigned char *)sd_cand, 16);
    } else {
        io_hide();
        strcpy(buf, names[sel]);
        io_show();
    }
    return 1;
}
static void rq_title_(void)
{
    sd_conv(sd_title, (unsigned char *)SD_NAME, 26);
    petscii_to_text(sd_title, sd_title);
}
#pragma rodata-name (pop)
#pragma code-name (pop)
/* Az OVL17-bol (legutobbi fajlok) hivhato nev-atalakito : betolti az OVL7-et, majd visszatolti a hivot ; a kimenet kepernyo-szoveg (mint a listaban) */
static void conv_text(char *d, const char *s, unsigned char n)
{
    unsigned char o = ovl_cur;
    ovl_load(7);
    sd_conv(d, (const unsigned char *)s, n);
    if (o) ovl_load(o);
    petscii_to_text(d, d);
}
static void rq_sizes_(void);
static void rq_bck_(void);
static unsigned char file_commit_(const char *title, unsigned char save, unsigned char newname);
/* Lista kirajzolasa utani ujraolvasas (gorgetes / lapozas utan is): beolvas, a tulgorgetest visszaigazitja, az SD-fajlok meretet lekerdezi. */
static unsigned char lp_op_(unsigned char op);                 /* az OVL17-ben */
static unsigned char lp(unsigned char op) { ovl_load(17); return lp_op_(op); }
static void rq_list(void)
{
    if (sd_pk) disk_busy(1);                    /* a C64U lassu lehet : homokora a nyil helyett */
    for (;;) {
        ovl_load(7);
        if (!rq_scan_()) {                      /* az SD-n a konyvtar nem olvashato : a gyokerre, vegul a lemezre esunk vissza */
            if (!lp(5)) lp(4);
            else { disk_busy(0); message(S_DISKERR, S_NOSD, 0, 0); sd_pk = 0; }
            pk_first = 1;
            continue;
        }
        if (nfiles < MAXFILES && fpage) {       /* tulgorgetve : az utolso teljes oldal */
            fpage = fpage + nfiles >= MAXFILES ? fpage + nfiles - MAXFILES : 0;
            continue;
        }
        break;
    }
    if (sd_pk) { ovl_load(12); rq_sizes_(); }
    ovl_load(12);
    rq_bck_();
    if (sd_pk) disk_busy(0);
}
/* A lemezes torles-valaszto (free_space): csak lemez, meretlekeres nelkul. */
#ifdef CMDMODE
static void ix_tick(void) { ix_go = 0; }
#else
static void ix_tick(void) { ovl_load(9); ix_tick_(); }
#endif
static void pick_frame_(const char *title, unsigned char newbtn);
static unsigned char pick_run(const char *title, unsigned char newbtn)
{
    if (pk_first) { ovl_load(8); pick_frame_(title, newbtn); pk_first = 0; }
    if (sd_pk) { ovl_load(7); lp_tail((char *)outbuf); }
    ovl_load(18);
    return pick_file_(title, newbtn);
}
static unsigned char pick_file(const char *title, unsigned char newbtn)
{
    unsigned char r;
    pk_first = 1;
    for (;;) {
        r = pick_run(title, newbtn);
        if (r != 252 && r != 253) return r;
        scan_dir(0);
    }
}
/* A fajlvalaszto (Open / Save as): az allapotgep. Vissza: 0 megszakitva, 1 meglevo fajl, 2 uj nev. */
static unsigned char choose(const char *title, unsigned char save)
{
    unsigned char r, nw;
    char *sv = (char *)outbuf + 256;
    lp(1);                                      /* az utvonal mentese (megszakitasnal visszaall) */
    sv[64] = (char)dev;                         /* megszakitasnal az egyseg visszaall */
    sd_pk = sd_ok && (sd_on || !filename[0]);   /* a dokumentum helye ; uj dokumentum : az SD, ha van */
    pk_fm = filename[0] ? doc_fmt : 1;          /* a dokumentum formatuma ; meg nincs : RTF */
    pk_btn = 1;
    pk_save = save;
    if (sd_pk) lp(3);                           /* elso hasznalat: a gyoker (SD, USB0, ...) ; utana az utoljara hasznalt mappa */
    fpage = 0;
    pk_first = 1;
    if (save) { ovl_load(7); pk_defname_(); }        /* a Save as nev alapertelmezese */
    for (;;) {
        dlabel[1] = dev >= 10 ? '1' : ' ';              /* "D 8" .. "D11" */
        dlabel[2] = (char)('0' + dev % 10);
        rq_list();
        r = pick_run(title, save);
        if (r == 252 || r == 253) continue;     /* gorgo / lapozas : ujraolvasas, csak a lista rajzolodik ujra */
        if (r == 255) break;
        pk_first = 1;
        if (r >= 245 && r <= 249) {             /* kapcsolo */
            if (r == 249 && !sd_pk) {            /* a lenyomott Disk ujra : a kovetkezo mukodo egyseg (8..11) */
                sv[65] = (char)dev;
                for (nw = 0; nw < 3; ++nw) {
                    dev = dev < 11 ? dev + 1 : 8;
                    ovl_load(14);
                    r = dev_try_();                            /* (egy most bekapcsolt 1571 : ketoldalas mod) */
                    if (!r) break;
                }
                if (nw == 3) dev = (unsigned char)sv[65];      /* nincs masik egyseg : marad */
                r = 249;
            }
            if (r >= 248) { sd_pk = (r == 248); if (sd_pk) lp(3); }
            else { pk_fm = r - 245; *(unsigned char *)0x02EC = 1; }
            fpage = 0;
            pk_first = 2;                       /* csak a gombsor es a lista rajzolodik ujra */
            continue;
        }
        nw = r == 254;
        if (nw) {                               /* a nevmezo szerint (pick_file_) */
            strcpy((char *)outbuf + 64, PKNAME);
        } else {
            ovl_load(7);
            r = rq_sel_(r);
            if (r == 2) { pk_first = 0; continue; }                            /* mappa : belepes (csak a lista rajzolodik ujra) */
            if (r == 3) { message(title, S_SDLONG, S_SDLONG2, 0); continue; }
        }
        ovl_load(9);
        if (!file_commit_(title, save, nw)) continue;
        if (sd_pk) { ovl_load(7); rq_title_(); }
        pk_btn = sd_pk = 0;
        return nw ? 2 : 1;
    }
    lp(2);
    dev = (unsigned char)sv[64];
    pk_btn = sd_pk = 0;
    return 0;
}


/* Pas assez de place : on laisse effacer un fichier du disque, ou changer de disque (Annuler dans la
   liste), puis fit_check recompte. Sauver ne doit jamais devenir impossible. */
static void free_space(void)
{
    unsigned char sel;
    char *n = (char *)outbuf + 64;
    fpage = 0;
    scan_dir(0);
    if (nfiles) {
        sel = pick_file(S_DELPICK, 0);
        if (sel < nfiles) {
            io_hide();
            strcpy(n, names[sel]);
            io_show();
            petscii_to_text((char *)outbuf + 100, n);
            if (message(S_DELPICK, (char *)outbuf + 100, S_DELQ, 1)) {
                strcpy(cmdname, "S0:");
                strcat(cmdname, n);
                cbm_open(15, dev, 15, cmdname);
                cbm_close(15);
            }
        }
    }
    redraw_all();
}

/* Verifie qu'un fichier de "bytes" octets tient sur le disque et prepare cmdname.
   Assez de place : "@0:" (remplace sans risque). Sinon, si l'ancien fichier du meme
   nom libere assez, apres confirmation il est efface d'abord. Sinon on propose d'effacer
   un autre fichier ou de changer de disque. */
static unsigned char fit_check(dpos bytes, const char *name)
{
    dpos nb = (bytes + 253) / 254;
    unsigned need = nb > 60000UL ? 60000u : (unsigned)nb;
    char *b;
    if (sd_on) return 1;
    for (;;) {
        scan_dir(name);
        strcpy(cmdname, "@0:");
        if (need <= blk_free) break;
        if (blk_old && need <= blk_free + blk_old) {
            if (!message(S_SAVEAS, S_REPL1, S_REPL2, 1)) return 0;
            strcpy(cmdname, "S0:");
            strcat(cmdname, name);
            cbm_open(15, dev, 15, cmdname);
            cbm_close(15);
            strcpy(cmdname, "0:");
            break;
        }
        b = (char *)outbuf;
        strcpy(b, S_NEEDFREE);
        b = utoa_simple(b + strlen(b), need);
        *b++ = '/';
        utoa_simple(b, blk_free);
        if (!message(S_SAVEAS, S_NOROOM, (char *)outbuf, 1)) return 0;
        free_space();
    }
    strcat(cmdname, name);
    strcat(cmdname, ",S,W");
    return 1;
}
#else
static unsigned char ask_filename(void)
{
    char *buf = (char *)outbuf + 64;          /* libre hors impression */
    strcpy(buf, filename);
    if (!ask_text(S_SAVEAS, S_FILENAME, buf, 16, 1)) return 0;
    strcpy(filename, buf);
    return 1;
}
#endif

#ifdef CMDMODE
#pragma code-name (push, "OVERLAY9")
#pragma rodata-name (push, "OVERLAY9")
/* 26f-U : the pictures after a PLM's text : for every decoded slot 'I', its number, its header (9), its pixels, its raw
   file (PNG / JPEG ...) ; read back into the store (the raw data at the raw area's end) */
static void img_plm_(unsigned char w)
{
#define h (outbuf + 300)                        /* (outbuf's end : no room in BSS ; the chunks use its first 256) */
#define t (outbuf + 310)
    unsigned char k;
    dpos a, n, o;
    if (!img_bank) return;
    if (w) {
        for (k = 0; k < 95; ++k) {
            a = (dpos)k << 13;
            reu_move(1, h, IIA(a + 0x1F40), 9);
            if (h[0] != 2) continue;
            t[0] = 'I'; t[1] = k;
            fw(t, 2); fw(h, 9);
            write_reu(IIA(a), (dpos)((h[7] + 1) >> 1) * h[8]);
            write_reu(IIA(0x200000UL + h[1] + ((dpos)h[2] << 8) + ((dpos)h[3] << 16)), h[4] | (h[5] << 8) | ((dpos)h[6] << 16));
        }
        return;
    }
    while (fr(t, 2) == 2 && t[0] == 'I' && t[1] < 95 && fr(h, 9) == 9) {
        a = (dpos)t[1] << 13;
        o = rraw[0] | (rraw[1] << 8) | ((dpos)rraw[2] << 16);
        h[1] = rraw[0]; h[2] = rraw[1]; h[3] = rraw[2];
        reu_move(0, h, IIA(a + 0x1F40), 9);
        n = (dpos)((h[7] + 1) >> 1) * h[8];
        a = IIA(a);
        for (k = 0; k < 2; ++k) {
            while (n) {
                t[0] = n > 256 ? 0 : (unsigned char)n;
                if (fr(outbuf, t[0] ? t[0] : 256) <= 0) return;
                reu_move(0, outbuf, a, t[0] ? t[0] : 256);
                a += t[0] ? t[0] : 256;
                n -= t[0] ? t[0] : 256;
            }
            n = h[4] | (h[5] << 8) | ((dpos)h[6] << 16);
            a = IIA(0x200000UL + o);
            o += n;
            rraw[0] = (unsigned char)o; rraw[1] = (unsigned char)(o >> 8); rraw[2] = (unsigned char)(o >> 16);
        }
        if (rimg < 0x20 + t[1]) rimg = 0x20 + t[1];
    }
}
#undef h
#undef t
#pragma rodata-name (pop)
#pragma code-name (pop)
static void img_plm(unsigned char w)            /* (resident : OVERLAY9, then the caller's overlay 6 again) */
{
    ovl_load(9);
    img_plm_(w);
    ovl_load(6);
}
#endif
/* Format PLM2 : "PLM2", longueur (2 octets), texte avec marqueurs. */
#ifdef REU
/* save_doc et load_named sont dans l'overlay 6 (RAM) : les versions residentes le chargent, puis font les
   appels qui chargent un autre overlay (RTF, bck_saved) une fois revenues. */
#pragma code-name (push, "OVERLAY6")
#pragma rodata-name (push, "OVERLAY6")
static unsigned char save_doc_(void)
#define SD_R(v) return v
#else
static void save_doc(void)
#define SD_R(v) return
#endif
{
#ifdef REU
    unsigned char head[8], hl = 6;
#define SAVELEN (doclen + win_base + suf_len)   /* tout le document, pas seulement la fenetre */
#define HEADLEN hl
#else
    unsigned char head[6];
#define SAVELEN doclen
#define HEADLEN 6
#endif
#ifdef RTF
    if (doc_fmt && filename[0]) SD_R(doc_fmt & 1 ? 1 : 3);      /* (26f-U : 3 Markdown, as RTF : write_rtf) */   /* RTF / texte : meme format, meme endroit */
#endif
#ifndef REU
    if (!filename[0] && !ask_filename()) SD_R(0);
#endif
    memcpy(head, "PLM2", 4);
    head[4] = (unsigned char)SAVELEN;
    head[5] = (unsigned char)(SAVELEN >> 8);
#ifdef REU
    if (SAVELEN > 65535UL) {                    /* PLM3 : longueur sur 4 octets */
        memcpy(head, "PLM3", 4);
        head[6] = (unsigned char)(SAVELEN >> 16);
        head[7] = (unsigned char)(SAVELEN >> 24);
        hl = 8;
    }
    if (!fit_check(SAVELEN + hl, filename)) SD_R(0);
    pg_begin(S_SAVING, SAVELEN);
#else
    strcpy(cmdname, "@0:");
    strcat(cmdname, filename);
    strcat(cmdname, ",S,W");
#endif
    sd_bad = 0;
    disk_busy(1);
    if (fo_w() == 0) {
        fw(head, HEADLEN);
#ifdef REU
        write_reu(0UL, win_base);
#endif
        fw(text, doclen);
#ifdef REU
        pg_add(doclen);
        write_reu(suf_end - suf_len, suf_len);
#endif
#ifdef CMDMODE
        img_plm(1);
#endif
        fc();
    }
    disk_busy(0);
#ifdef REU
    pg_end();
#endif
    if (disk_status() >= 20) { show_disk_error(); SD_R(0); }
    dirty = 0;
    shown_dirty = 255;                          /* le titre (le nom) se redessine toujours */
    draw_status();
    SD_R(2);
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
#ifdef RTF
static void save_as(void);
static void txt_strip(void);
static unsigned char file_kind(void);          /* 0 PLM, 1 RTF, 2 szoveg, 3 bináris fajlnak tunik */
#endif
static void save_doc(void)
{
    unsigned char r;
#ifdef RTF
    if (!filename[0]) { save_as(); return; }                /* nouveau document : le selecteur (format, disque ou SD) */
#endif
    ovl_load(6);
    r = save_doc_();
    if (r == 1) rtf_write(filename);
    else if (r == 3) {                          /* texte seul : la mise en forme se perd (avertissement), puis disparait de l'ecran */
        r = has_fmt();
        if (r && !cmd_yes && !message(S_SAVETXT, S_TXTLOSS, S_TXTASK, 1)) return;
        txt_write(filename);
        if (op_ok && r) txt_strip();
    }
    else if (r == 2) bck_saved();
}
#endif

#ifdef CMDMODE
/* 26f-U (resident : called from the overlays and the commands) : an empty image store (a new document, an RTF / text opened, the start) : the slots from the first, the raw area
   from 0, every slot header's state 0 (the REU keeps old ones : the image tool would count their raw data as used) */
static void img_clear(void)
{
    static const unsigned char z = 0;
    unsigned char k;
    rimg = 0x1F;
    rraw[0] = rraw[1] = rraw[2] = 0;
    if (img_bank)
        for (k = 0; k < 95; ++k) reu_move(0, (void *)&z, IIA(0x1F40UL) + ((dpos)k << 13), 1);
}
#endif
#ifdef REU
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
#endif
static void new_doc_(void)
{
#ifdef REU
    win_base = suf_len = lines_before = 0; lines_exact = 1; ix_reset();
    win_style = sc_ok = win_al_ok = 0;
    first_mark = 0xFFFFFFFFUL;
#endif
    doclen = 0;
    cursor = 0;
    anchor = NOSEL;
    top = 0;
    style = 0;
    dirty = 0;
    filename[0] = 0;
#ifdef REU
    sd_on = 0;
#endif
#ifdef RTF
    doc_fmt = 0;
#endif
#ifdef REU
    jr_ok = 0;
    jr_clear();
#endif
#ifdef CMDMODE
    cmd_new = 1;
#endif
    layout_all();
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void new_doc(void)
{
    ovl_load(8);
    new_doc_();
#ifdef CMDMODE
    img_clear();                                /* 26f-U : the image store emptied too (also at the start) */
#endif
}
#else
#define new_doc new_doc_
#endif

#ifndef REU
/* PLM1 (versions 1.0 et 1.1) : texte puis un octet de style par caractere.
   Le texte est lu en fin de tampon, puis fusionne au debut avec ses marqueurs. */
static unsigned char load_plm1(unsigned n)
{
    unsigned r = MAXDOC - n, w = 0, k;
    unsigned char st = 0, *chunk = outbuf, c, i;  /* tampon d'impression, libre ici */
    cbm_read(2, &text[r], n);
    for (k = 0; k < n; k += 64) {
        c = (unsigned char)(n - k > 64 ? 64 : n - k);
        cbm_read(2, chunk, c);
        for (i = 0; i < c; ++i) {
            if ((chunk[i] & 7) != st) {
                st = chunk[i] & 7;
                if (w >= r) return 0;
                text[w++] = MARK(st);
            }
            if (w > r) return 0;
            text[w++] = text[r++];
        }
    }
    doclen = w;
    return 1;
}
#endif

#ifdef REU
/* ------------------------------------------------------------------ */
/* Fenetre glissante                                                   */

/* Le document par positions globales : fenetre (dans text[], ou rangee dans le
   bloc-notes du REU pendant l'impression), debut en bas, suffixe en haut. */
static unsigned char win_in_reu;        /* la fenetre est dans le bloc-notes, pas dans text[] */
static unsigned print_win;

static unsigned win_len(void)
{
    return win_in_reu ? print_win : doclen;
}

static dpos doc_total(void)
{
    return win_base + win_len() + suf_len;
}

/* n octets du document a partir de la position g, vers dst. */
static void doc_read(unsigned char *dst, dpos g, unsigned n)
{
    dpos wend = win_base + win_len();
    unsigned k;
    for (; n; dst += k, g += k, n -= k) {
        k = n;
        if (g < win_base) {
            if (win_base - g < k) k = (unsigned)(win_base - g);
            reu_move(1, dst, g, k);
        } else if (g < wend) {
            if (wend - g < k) k = (unsigned)(wend - g);
            if (win_in_reu) reu_move(1, dst, suf_end + (g - win_base), k);
            else memcpy(dst, text + (unsigned)(g - win_base), k);
        } else {
            reu_move(1, dst, suf_end - suf_len + (g - wend), k);
        }
    }
}

/* Debut du paragraphe contenant la position p : la plus grande position s <= p
   dont l'octet precedent est un CR (ou 0). A defaut en 8 Ko : p lui-meme.
   (para_start et style_at sont dans l'overlay 11 ; les versions residentes rechargent l'overlay precedent apres l'appel.) */
extern unsigned char ovl_cur;
static dpos para_start(dpos p);
static unsigned char style_at(dpos p);
#pragma code-name (push, "OVERLAY11")
#pragma rodata-name (push, "OVERLAY11")
static dpos para_start_(dpos p)
{
    unsigned n, i;
    dpos lim = p > 8192 ? p - 8192 : 0, q = p;
    while (q > lim) {
        n = q - lim > 256 ? 256 : (unsigned)(q - lim);
        doc_read(fbuf, q - n, n);
        for (i = n; i; --i) if (fbuf[i - 1] == CR) return q - n + i;
        q -= n;
    }
    return lim ? p : 0;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static dpos para_start(dpos p) { dpos r; unsigned char o = ovl_cur; ovl_load(11); r = para_start_(p); if (o) ovl_load(o); return r; }

/* Style en vigueur au debut de la position p : le dernier marqueur avant p.
   Un intervalle [sc_lo1, sc_hi] garde le dernier resultat : sans marqueur entre
   ces bornes le style est le meme. sc_hi redescend a p pour que les
   modifications faites a partir de p ne rendent pas le cache faux. */
#pragma code-name (push, "OVERLAY11")
#pragma rodata-name (push, "OVERLAY11")
static unsigned char style_at_(dpos p)
{
    unsigned n, i;
    dpos q = p, lo = 0;
    unsigned char st = 0;
    if (p <= first_mark) return 0;              /* aucun marqueur avant p */
    if (sc_ok && p >= sc_lo1 && p <= sc_hi) { sc_hi = p; return sc_st; }
    while (q) {
        if (sc_ok && q >= sc_lo1 && q <= sc_hi) { st = sc_st; lo = sc_lo1; break; }
        n = q > 256 ? 256 : (unsigned)q;
        doc_read(fbuf, q - n, n);
        for (i = n; i; --i) {
            if (IS_MARK(fbuf[i - 1])) { st = STATE(fbuf[i - 1]); lo = q - n + i; q = n; break; }
        }
        q -= n;
    }
    sc_lo1 = lo;
    sc_hi = p;
    sc_st = st;
    sc_ok = 1;
    return st;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static unsigned char style_at(dpos p) { unsigned char r, o = ovl_cur; ovl_load(11); r = style_at_(p); if (o) ovl_load(o); return r; }

/* Le texte qui quitte la fenetre ou qu'on y retrouve peut contenir des marqueurs
   nouveaux : first_mark ne doit jamais depasser le premier du document. */
static void note_marks(const unsigned char *q, unsigned n, dpos base)
{
    unsigned i;
    if (base >= first_mark) return;
    for (i = 0; i < n; ++i) if (IS_MARK(q[i])) { first_mark = base + i; return; }
}

/* Le texte a partir de la ligne T (>= 1) quitte la fenetre : il retourne au
   debut du suffixe. Si le texte garde finit par CR, la mise en page a une ligne
   vide finale, comme layout_from. */
static void cut_tail(unsigned T)
{
    unsigned c = lstart[T], extra = doclen - c;
    unsigned char st = lstyle[T];
    note_marks(text + c, extra, win_base + c);
    suf_len += extra;
    reu_move(0, text + c, suf_end - suf_len, extra);
    doclen = c;
    anchor_fix();
    nlines = T;
    if (text[c - 1] == CR) { lstyle[nlines] = st; lstart[nlines++] = c; }
    lstart[nlines] = c;
}

/* layout_from s'arrete a MAXLINES lignes : le reste retourne dans le suffixe. */
static void trim_lines(void)
{
    if (nlines >= MAXLINES) cut_tail(nlines - 1);
}

/* Remplit la fenetre depuis le suffixe jusqu'a FILL octets, en retordant a
   partir de la derniere ligne (elle s'arretait au bord de la fenetre). */
static unsigned fill_lim = FILL;                /* meddig tolti az ablakot a pull_tail (ha egy sort sem lehet eldobni : MAXDOC - ROOM) */
static void pull_tail(void)
{
    unsigned m, i;
    if (doclen >= fill_lim || !suf_len) return;
    m = fill_lim - doclen;
    if (m > suf_len) m = (unsigned)suf_len;
    reu_move(1, text + doclen, suf_end - suf_len, m);
    suf_len -= m;
    doclen += m;
    anchor_fix();
    i = nlines - 1;
    layout_from(i, lstart[i], lstyle[i]);
    trim_lines();
}

/* Les fonctions qui glissent la fenetre sont dans l'overlay 11 ; les versions residentes (stubs) chargent l'overlay,
   appellent, puis rechargent l'overlay precedent : on peut donc les appeler depuis un autre overlay. */
#pragma code-name (push, "OVERLAY11")
#pragma rodata-name (push, "OVERLAY11")
/* Les L premieres lignes (L >= 1) sortent de la fenetre par le haut, vers le
   REU. Le curseur reste a l'ecran : il est au moins 25 lignes plus bas. */
static void drop_head(unsigned L)
{
    unsigned c = lstart[L], i;
    note_marks(text, c, win_base);
    reu_move(0, text, win_base, c);
    fmove((unsigned)text, (unsigned)(text + c), doclen - c);
    doclen -= c;
    win_base += c;
    win_al_ok = 0;
    win_style = lstyle[L];
    lines_before += L;
    for (i = L; i < nlines; ++i) lstyle[i - L] = lstyle[i];
    for (i = L; i <= nlines; ++i) lstart[i - L] = lstart[i] - c;
    nlines -= L;
    cursor -= c;
    anchor_fix();
    top = top > L ? top - L : 0;
}

/* Vers la fin du document : le haut sort, la suite du suffixe entre. */
static void slide_fwd_(void)
{
    unsigned L, i = nlines - 1, lim = top > 3 ? top - 3 : 0;      /* on ne touche pas aux lignes de l'ecran (3 lignes de marge : une fenetre petite ne doit pas se bloquer) */
    for (L = 1; L < nlines && lstart[L] < STEP; ++L) ;
    if (L > lim) L = lim;
    if (L) drop_head(L); else fill_lim = MAXDOC - ROOM;     /* nincs mit eldobni : az ablak telibb (kis ablak ne akadjon el) */
    pull_tail();
    fill_lim = FILL;
    draw_lines(i - L, nlines);
}

/* Vers le debut : le morceau qui precede la fenetre, a partir d'un debut de
   paragraphe, revient, et le bas sort si la place manque. Si le texte qui suit
   a change depuis, la mise en page de toute la fenetre en tient compte. */
static void slide_back_(void)
{
    unsigned len, T = nlines, ts, nP;
    unsigned char all, st;
    dpos s0;
    if (!win_base) return;
    s0 = para_start(win_base - 1);              /* az elozo bekezdes (vagy a ceges eleje) */
    len = (unsigned)(win_base - s0);
    if (!len || len > FILL) return;
    st = style_at(s0);
    if (doclen + len > FILL) {
        while (T && lstart[T] + len > FILL) --T;
        if (T < top + VISIBLE + 2) return;      /* la coupure doit rester sous l'ecran */
        cut_tail(T);
    }
    ts = lstart[top] + len;
    fmove((unsigned)(text + len), (unsigned)text, doclen);
    reu_move(1, text, s0, len);
    win_base = s0;
    doclen += len;
    win_al_ok = 0;
    win_style = st;
    lstyle[0] = win_style;                      /* relayout repart du style de la ligne 0 */
    relayout(0, 0, len, &all);                  /* le morceau est une insertion en 0 */
    nP = line_of(len);
    lines_before = lines_before > nP ? lines_before - nP : 0;
    if (!s0) { lines_before = 0; lines_exact = 1; }      /* retour au debut du document */
    cursor += len;
    anchor_fix();
    top = line_of(ts);
    draw_lines(nP ? nP - 1 : 0, nP + 1);
    trim_lines();
}

/* La fenetre repart de B (debut de paragraphe) : tout le reste est range dans
   le REU, le trou entre le debut et le suffixe se deplace jusqu'a B. */
static void relocate_(dpos B)
{
    dpos d;
    unsigned k;
    unsigned char st;
    if (nlines) bpl_est = (bpl_est * 7 + doclen / nlines) / 8;
    if (!bpl_est) bpl_est = 1;
    note_marks(text, doclen, win_base);
    st = style_at(B);
    reu_move(0, text, win_base, doclen);
    win_base += doclen;
    doclen = 0;
    while (win_base < B) {
        d = B - win_base;
        k = d > MAXDOC ? MAXDOC : (unsigned)d;
        reu_move(1, text, suf_end - suf_len, k);
        reu_move(0, text, win_base, k);
        win_base += k;
        suf_len -= k;
    }
    while (win_base > B) {
        d = win_base - B;
        k = d > MAXDOC ? MAXDOC : (unsigned)d;
        win_base -= k;
        reu_move(1, text, win_base, k);
        suf_len += k;
        reu_move(0, text, suf_end - suf_len, k);
    }
    win_al_ok = 0;
    win_style = st;
    lines_before = B / bpl_est;                 /* estimation : le nombre exact de lignes avant B n'est pas connu */
    lines_exact = !B;
    ix_go = 1;
    anchor_fix();
    layout_all();
    pull_tail();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void slide_fwd(void) { unsigned char o = ovl_cur; ovl_load(11); slide_fwd_(); if (o) ovl_load(o); }
static void slide_back(void) { unsigned char o = ovl_cur; ovl_load(11); slide_back_(); if (o) ovl_load(o); }
static void relocate(dpos B) { unsigned char o = ovl_cur; ovl_load(11); relocate_(B); if (o) ovl_load(o); }

#ifdef REUTEST
static unsigned char checks, fails;
static unsigned sumlines(void)
{
    unsigned s = 0, i;
    for (i = 0; i <= nlines; ++i) s = ((s << 1) | (s >> 15)) ^ lstart[i];
    for (i = 0; i < nlines; ++i) s = ((s << 1) | (s >> 15)) ^ lstyle[i];
    return s;
}
/* La mise en page incrementale doit egaler une mise en page complete. */
static void selfcheck(void)
{
    unsigned a = sumlines(), n = nlines;
    layout_all();
    ++checks;
    if (a != sumlines() || n != nlines) ++fails;
    POKE(0x03ED, checks);
    POKE(0x03EE, fails);
}
/* Etat de la fenetre, relisible par l'API ($02C0 : win_base (3), suf_len (3),
   lines_before (3), nlines (2)). */
static void dbg_state(void)
{
    unsigned char *d = (unsigned char *)0x02C0;
    d[0] = (unsigned char)win_base; d[1] = (unsigned char)(win_base >> 8); d[2] = (unsigned char)(win_base >> 16);
    d[3] = (unsigned char)suf_len; d[4] = (unsigned char)(suf_len >> 8); d[5] = (unsigned char)(suf_len >> 16);
    d[6] = (unsigned char)lines_before; d[7] = (unsigned char)(lines_before >> 8); d[8] = (unsigned char)(lines_before >> 16);
    d[9] = (unsigned char)nlines; d[10] = (unsigned char)(nlines >> 8);
}
#endif

/* Apres chaque touche ou clic : garde le curseur loin des bords de la fenetre
   et au moins ROOM octets libres. Le curseur ne bouge pas a l'ecran. */
static void maybe_slide(void)
{
    if (!reu_on) return;
    if (MAXDOC - doclen < ROOM) { if (top >= 12) slide_fwd(); else slide_back(); }
    else if (suf_len && top + VISIBLE + 4 > nlines) slide_fwd();       /* le bas de l'ecran approche la fin de la fenetre */
    else if (win_base && top < 3) slide_back();                         /* le haut de l'ecran approche le debut */
    else {
#ifdef REUTEST
        dbg_state();
#endif
        return;
    }
#ifdef REUTEST
#ifndef NOCHECK
    selfcheck();
#endif
    dbg_state();
#endif
    draw_status();
}

/* Amene la plage globale [lo, hi) dans la fenetre. */
static void goto_global(dpos lo, dpos hi)
{
    if (lo >= win_base && hi <= win_base + doclen) return;
    relocate(para_start(lo > 400 ? lo - 400 : 0));     /* 400 + un paragraphe (<= ~1200) doit tenir dans FILL */
}

/* PLM2 de n octets, trop grand pour la fenetre : tout le fichier va dans le
   suffixe (par morceaux de 256), puis la fenetre se remplit depuis son debut. */
static unsigned char load_big(dpos n)
{
    unsigned k;
    dpos dst = suf_end - n;
    suf_len = n;
    first_mark = 0xFFFFFFFFUL;
    pg_begin(S_LOADING, n);
    for (; n; n -= k, dst += k) {
        k = n > 256 ? 256 : (unsigned)n;
        if ((unsigned)fr(outbuf, k) != k) { pg_end(); return 0; }
        note_marks(outbuf, k, suf_len - n);
        reu_move(0, outbuf, dst, k);
        pg_add(k);
    }
    pg_end();
    doclen = 0;
    layout_all();
    pull_tail();
    return 1;
}
#endif

#ifdef REU
#pragma code-name (push, "OVERLAY6")
#pragma rodata-name (push, "OVERLAY6")
static void load_named_(void)
#else
static void load_named(void)
#endif
{
#ifdef REU
    unsigned char head[8], ok = 1;
    dpos n;
#else
    unsigned char head[6], ok = 1;
    unsigned n;
#endif
#ifdef REU
    disk_busy(1);
    if (fo_r(filename) != 0) { disk_busy(0); disk_status(); show_disk_error(); return; }
#else
    strcpy(cmdname, filename);
    strcat(cmdname, ",S,R");
    disk_busy(1);
    if (co2() != 0) { disk_busy(0); disk_status(); show_disk_error(); return; }
#endif
#ifdef RTF
    doc_fmt = 0;
#endif
    fr(head, 6);
    n = head[4] | (head[5] << 8);
#ifdef REU
    if (!memcmp(head, "PLM3", 4)) {
        fr(head + 6, 2);
        n |= ((dpos)head[6] << 16) | ((dpos)head[7] << 24);
    }
    win_base = suf_len = lines_before = 0; lines_exact = 1; ix_reset();
    win_style = sc_ok = win_al_ok = 0;
    first_mark = 0xFFFFFFFFUL;
    if (reu_on && n > MAXDOC && n <= suf_end && (!memcmp(head, "PLM2", 4) || !memcmp(head, "PLM3", 4))) {
        ok = load_big(n);
    } else
#endif
    if (!memcmp(head, "PLM2", 4) && n <= MAXDOC) {
        fr(text, (unsigned)n);
        doclen = (unsigned)n;
#ifndef REU
    } else if (!memcmp(head, "PLM1", 4) && n <= MAXDOC) {
        ok = load_plm1((unsigned)n);
#endif
    } else {
        ok = 0;
    }
#ifdef CMDMODE
    img_clear();                                /* (the pictures after the text : into the store) */
    if (ok) img_plm(0);
#endif
    fc();
    disk_busy(0);
    if (!ok) {
        doclen = 0;
#ifdef REU
        suf_len = 0;
#endif
        message(S_OPEN, S_BADFILE, 0, 0);
    }
    else if (disk_status() >= 20) { show_disk_error(); return; }
#ifdef REU
    op_ok = ok;
#endif
    cursor = 0;
    anchor = NOSEL;
    top = 0;
    dirty = 0;
    layout_all();
    style = style_before(0);
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void load_named(void) { ovl_load(6); load_named_(); }
#endif

#ifdef RTF
/* Format du fichier "filename" (disque ou SD) d'apres son contenu : 0 Plume, 1 RTF, 2 texte */

#pragma code-name (push, "OVERLAY15")
#pragma rodata-name (push, "OVERLAY15")
/* A fajl fajtaja a tartalmabol: 0 PLM, 1 RTF, 2 szoveg, 3 szovegkent nem megjelenitheto (bináris) fajl. */
static unsigned char file_kind_(void)
{
    unsigned char r = 2, c;
    unsigned n, i, ctl = 0;
    if (fo_r(filename) == 0) {
        n = (unsigned)fr(outbuf, 256);
        if (n >= 5 && !memcmp(outbuf, "{\\rtf", 5)) r = 1;
        else if (n >= 5 && !memcmp(outbuf, "PLM", 3)) r = 0;
        else {
            for (i = 0; i < n; ++i) {
                c = outbuf[i];
                if (!c) { r = 3; break; }                         /* NUL : biztosan bináris */
                if (c < 32 && c != 9 && c != 10 && c != 13) ++ctl;
            }
            if (r == 2 && ctl > (n >> 4)) r = 3;                  /* sok vezerlokarakter */
        }
        fc();
        if (r == 3 && !message(S_OPEN, S_BIN1, S_BIN2, 1)) r = 4;      /* bináris : figyelmeztetes, 4 = megszakitva */
    }
    return r;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static unsigned char file_kind(void) { ovl_load(15); return file_kind_(); }
/* Charge "filename" (disque ou SD) dans le format que son contenu indique. */
static void ftp_uncache(void);
static void load_any(void)
{
    unsigned char k, b;
    if (sd_on) ftp_uncache();                   /* FTP : friss fajl (a gyorsitotar torlese) es a letoltes kivarasa az elso megnyitas elott */
    k = file_kind();
    b = k == 3;
    if (k == 4) return;                         /* bináris fajl, a felhasznalo megszakitotta */
    if (b) k = 2;
    if (k && !reu_on) { message(S_OPENRTF, S_NEEDREU, 0, 0); return; }
    if (k == 1) rtf_open();
    else if (k == 2) txt_open();
    else load_named();
    if (b && op_ok) { filename[0] = 0; draw_title(); }     /* nev nelkul : a Save mindig uj nevet kerdez, az eredeti sosem irodik felul */
}
#endif

#ifdef REU
/* Uj dokumentum / masik fajl megnyitasa elott : nem mentett valtozas (dirty), vagy csak a gyorsmentes (.bck) tartja oket. */
static unsigned char leave_ok(const char *title)
{
    if (dirty) return message(title, S_LOSE, 0, 1);
    if (jr_ok && jr_len != jb && message(title, S_QUICK1, S_QUICK2, 2)) save_doc();      /* Save : teljes mentes ; No save : tovabb (a .bck megorzi) */
    return 1;
}

static unsigned char rc_k = 255;                /* legutobbi fajl megnyitasa : a sorszama (0..4), 255 : a valaszto ablak */
static void open_doc(void)
{
    if (!leave_ok(S_OPEN)) return;
    if (rc_k < 5 ? rc(2 + rc_k) && (lp(2), ovl_load(7), rq_title_(), 1) : choose(S_PICK, 0) == 1) {
        sd_on = sd_sel;
        op_ok = 0;
        load_any();
        if (op_ok) { bck_loaded(); rc(1); } else { sd_on = 0; filename[0] = 0; }
    }
    redraw_all();
}
#else
static void open_doc(void)
{
    struct cbm_dirent e;
    unsigned char count = 0, i, sel = 255, rows;
    char *shown = inputbuf;
    if (dirty && !message(S_OPEN, S_LOSE, 0, 1)) return;
    if (cbm_opendir(1, dev) == 0) {
        while (count < MAXFILES && !cbm_readdir(1, &e)) {
            if (e.type == CBM_T_SEQ) { io_hide(); strcpy(names[count++], e.name); io_show(); }
        }
        cbm_closedir(1);
    }
    if (!count) {
        if (disk_status() >= 20) show_disk_error(); else message(S_OPEN, S_NOFILES, 0, 0);
        return;
    }
    rows = (unsigned char)((count + 1) / 2);
    panel(4, (unsigned char)(rows + 6), DLG_X, DLG_W);
    put_text(DLG_X + 16, 5, S_PICK, BOLD);
    for (i = 0; i < count; ++i) {
        io_hide();
        strcpy(shown, names[i]);
        io_show();
        petscii_to_text(shown, shown);
        put_text(DLG_X + 16 + (i & 1) * 112, (unsigned char)(7 + i / 2), shown, 0);
    }
    button(BTN_CANCEL_X, (unsigned char)(8 + rows), S_CANCEL);
    while (sel == 255) {
        poll_mouse();
        key = read_key();
        if (key == 3 || on_button(BTN_CANCEL_X, (unsigned char)(8 + rows))) break;
        if (clicked && mouse_y / 8 >= 7 && mouse_y / 8 < 7 + rows) {
            i = (unsigned char)((mouse_y / 8 - 7) * 2 + (mouse_x >= DLG_X + 128));
            if (i < count) sel = i;
        }
    }
    if (sel != 255) {
        io_hide();
        strcpy(filename, names[sel]);
        io_show();
        load_named();
    }
    redraw_all();
}
#endif

/* ------------------------------------------------------------------ */
/* Impression sur MPS-803 (bus serie, peripherique 4)                  */
/* Largeur A4 avec 3 cm de marge de chaque cote : 15 cm de texte.      */

#define PRINT_CARDS 60
#define PRINT_LEFT  71
#define PRINT_W     354
#define TEXT_LEFT   12
#define TEXT_COLS   59
#define WIDE_LEFT   6
#define WIDE_COLS   29
#define TEAR_GRAPH  12
#define TEAR_TEXT   8
#define PGK 64                                  /* a nyomtatas haladasa 64x finomabb : a kis dokumentum savja is vegigmegy */
#define PGB(x) ((unsigned)(x) << 6)

/* La ligne en cours de dessin (strip) n'est plus lue quand une passe part :
   elle partage donc la place de outbuf. rows, lui, vit en meme temps que
   outbuf (emit_pass), il garde la sienne. */
#define strip outbuf
#ifdef REU
/* Pas de tampon propre : la fin de text[] sert, les morceaux du document sont plus courts. */
#define PMAX (MAXDOC - 14 * PRINT_CARDS)
#define rows ((unsigned char (*)[PRINT_CARDS])(text + PMAX))
#else
static unsigned char rows[14][PRINT_CARDS];
#endif
/* Mode texte de l'imprimante : lettre de base des codes 128 a 180 (oe -> O ; guillemets, degre, euro -> espace). */
static const char accent_base[] = "aaaceeeeiioouuuAACEEEEIIOUUU      aoaAOAaAiIoOuUoOuUO";
#ifdef CMDMODE
/* 26f-U : pages on paper. A counting pass (pg_dry : nothing sent) gives the pages, then pages pg_from .. pg_to are sent.
   Graphics : PG_LPP lines a page, never cut by its end (the rest of the page fed : the virtual printer's page holds PG_ROWS
   rows of 1/216") ; text : the printer's own 60 lines. The last page ejected after the print (print_flush). */
#define PG_ROWS 2143
extern unsigned pg_n, pg_from, pg_to, pg_r;   /* (src/reu.s : resident, the two print overlays use them) */
extern unsigned char pg_l, pg_prev, pg_lpp, pg_dry, pg_any, pg_stop, pg_k;
unsigned char __fastcall__ pg_line(unsigned char k);  /* k lines next : 1 send them, 2 a page ended before them (pg_prev its lines) */
unsigned char __fastcall__ pg_line13(unsigned char k);    /* (the same in OVERLAY13 : src/pgline13.s) */
#else
#define pg_line(k) 1
#define pg_dry 0
#define pg_stop 0
#endif
#ifdef REU
#ifdef REU
#pragma code-name (push, "OVERLAY2")           /* toute l'impression est dans l'overlay 2 */
#pragma rodata-name (push, "OVERLAY2")
#endif
static unsigned char pending;
static unsigned char print_ok;

#define stop_pressed() (PEEK(0x91) == 0x7F)

#ifdef REUTEST
static unsigned char pr_sink;
static unsigned pr_sum, pr_cnt;
#endif
static void pr_send(const void *data, unsigned n)
{
    if (!print_ok || !n) return;
#ifdef REUTEST
    if (pr_sink) {                      /* test : somme des octets autres que espace et CR */
        const unsigned char *d = data;
        for (; n; --n, ++d) if (*d != ' ' && *d != CR) { pr_sum = ((pr_sum << 1) | (pr_sum >> 15)) ^ *d; ++pr_cnt; }
        *(unsigned *)0x02B0 = pr_sum;
        *(unsigned *)0x02B2 = pr_cnt;
        return;
    }
#endif
    cbm_write(4, data, n);
    if (cbm_k_readst() & 0x80) print_ok = 0;
}

static void pr_byte(unsigned char b)
{
    pr_send(&b, 1);
}

static void emit_pass(void)
{
    unsigned char card, mask, r, b, *o = outbuf;
    *o++ = 8;
    for (card = 0; card < PRINT_CARDS; ++card) {
        for (mask = 0x80; mask; mask >>= 1) {
            b = 0x80;
            for (r = 0; r < 7; ++r) {
                if (rows[r][card] & mask) b |= 1 << r;
            }
            *o++ = b;
        }
    }
    *o++ = CR;
    pr_send(outbuf, (unsigned)(o - outbuf));
    pending -= 7;
    memmove(rows[0], rows[7], pending * PRINT_CARDS);
#ifdef CMDMODE
    pg_r += 21;                                 /* (7 dots : 21 rows of 1/216") */
#endif
}
static void pass_pad(void)                      /* the rows so far, blank below them : a pass (none so far : a blank one) */
{
    memset(rows[pending], 0, (7 - pending) * PRINT_CARDS);
    pending = 7;
    emit_pass();
}

#ifdef REU
/* Le document entier, par morceaux. La fenetre (modifications comprises) est
   rangee en banque 2 le temps de l'impression, text[] sert de tampon : on y
   charge des morceaux du document coupes apres un CR, pour que leur derniere
   ligne soit complete. print_g : position dans le document de text[0]. */
static dpos print_g;

/* Charge le morceau suivant dans text[] ; 0 s'il n'y en a plus. */
static unsigned char print_more(void)
{
    dpos n;
    unsigned k;
    print_g += doclen;
    n = doc_total() - print_g;
    if (!n) return 0;
    k = n > PMAX ? PMAX : (unsigned)n;
    doc_read(text, print_g, k);
    if (k < n) {
        while (k && text[k - 1] != CR) --k;
        if (!k) k = n > PMAX ? PMAX : (unsigned)n;   /* paragraphe plus long que le morceau */
    }
    doclen = k;
    return 1;
}

static void print_begin(void)
{
    print_win = doclen;
    reu_move(0, text, suf_end, doclen);
    win_in_reu = 1;
    print_g = 0;
    doclen = 0;
    print_more();
}

static void print_end(void)
{
    win_in_reu = 0;
    doclen = print_win;
    reu_move(1, text, suf_end, doclen);
}
#endif

#ifdef REU
/* Bekezdes-igazitas nyomtataskor : a sor eltolasa (ln_off) es a sorkizaras toldasa (ln_sp/ln_ex/ln_rem) ; nincs uj valtozo (a rezidens memoria tele) :
   a ln_al 7. bitje "uj bekezdes kezdodik" ; Q ciklusvaltozo, X szelesseg, S stilus, L utolso-sor jelzo, C bajt (a hivo szabad valtozoi) */
#define PA_LINE(Q, X, S, J, C) { if (ln_al & 0x80) ln_al = (p < doclen && IS_AL(text[p])) ? AL_OF(text[p]) : 0; geom(p, n, st, PRINT_W); }
#define PA_END() { if (n && text[n - 1] == CR) ln_al = 0x80; }
#define PA_INIT() { ln_al = 0x80; }
#define PA_OFF ln_off
#define PA_ADD() { if (c == ' ') x += ln_add(); }
#define PA_ADD0()
#else
#define PA_LINE(Q, X, S, L, C)
#define PA_END()
#define PA_INIT()
#define PA_OFF 0
#define PA_ADD()
#define PA_ADD0()
#endif
#ifdef CMDMODE
unsigned __fastcall__ pr_spec(unsigned p);      /* src/prspec.s (OVERLAY2) : tables, pictures on paper */
extern unsigned char pr_pion;                   /* (its picture under way : 1) */
unsigned __fastcall__ pr_spec13(unsigned p);    /* (the same in OVERLAY13 : the colour print) */
#if MAXDOC != 3200u
#error "src/prspec.s knows the place of rows : MAXDOC"
#endif
extern unsigned char pr_pict;                   /* it found a picture : pr_pic prints it */
#endif
static void print_graphics(void)
{
    unsigned p = 0, n, q, x, i;
    unsigned char r, card, st = 0, c, g, k;
    pending = 0;
    wrap_width = PRINT_W;
    PA_INIT();
    while (print_ok && !stop_pressed()) {
        n = next_line(p, st);
#ifdef REU
        pg_add(PGB(n - p));
#endif
        PA_LINE(q, x, r, 1, c);
#ifdef CMDMODE
        k = 1;                                  /* a picture : all its strips (and the line after them) at its first : never cut by a page end */
        if (pr_pion) k = 0;
        else {
            for (i = p; text[i] == 0x0B || text[i] == 0x0C || text[i] == 0x09; ++i) ;
            if (text[i] == 0x0A && img_bank && text[i + 2] > 0x20) k = (text[i + 2] - 0x20) * 2 + 1;
        }
        g = pg_line(k);
        if (pg_stop) break;
        if (g & 2) {                            /* the page's end : the paper on to the next one (passes through outbuf : */
            do pass_pad(); while (pg_r < PG_ROWS);     /* before the strip, outbuf too, is drawn ; the rows so far first) */
            pg_r -= PG_ROWS;
        }
#endif
        memset(strip, 0, PRINT_CARDS * 8);      /* nem sizeof : REU-ban az outbuf mutato */
        gbase = (unsigned)strip;
        x = PRINT_LEFT + PA_OFF;
#ifdef CMDMODE
        q = pr_spec(p);                         /* 26f-U : a table line, a picture strip : drawn there */
        if (q) n = q - 1;
        else
#else
        g = 1;
#endif
        {
        if (g & 1) for (q = p; q < n; ++q) {
            c = text[q];
            if (IS_MARK(c)) { st = STATE(c); continue; }
            if (c < ' ') continue;
            gch = c;
            gstyle = st & 7;
            gx = x;
            draw_glyph();
            x += CW(c, st);
            PA_ADD();
        }
        PA_END();
        st = next_style;
        }
        if (g & 1) {
        for (r = 0; r < 8; ++r) {
            for (card = 0; card < PRINT_CARDS; ++card) rows[pending + r][card] = strip[card * 8 + r];
        }
        pending += 8;
        while (pending >= 7) emit_pass();
        }
#ifdef REU
        if (n >= doclen) {
            if (!print_more()) break;
            p = 0;                      /* le style courant (st) continue */
        } else p = n;
#else
        if (n >= doclen) break;
        p = n;
#endif
    }
    wrap_width = TEXT_W;
    if (pending) pass_pad();
#ifndef CMDMODE
    pr_byte(8);
    for (r = 0; r < TEAR_GRAPH; ++r) pr_byte(CR);
#endif
    pr_byte(15);
}

#ifndef CMDMODE
#include "prtext.h"
#endif

#ifdef CMDMODE
#pragma code-name (push, "OVERLAY7")           /* (26f-U : its own overlay : the room of overlay 2 for tables and pictures) */
#pragma rodata-name (push, "OVERLAY7")
/* 26e-U : "Write print to file" : the Ultimate's virtual printer flushed through its own REST API (UCI HTTP target) :
   the menu opened, F1 > Printer > Flush/Eject chosen with key taps, the menu closed (the C64 keeps running meanwhile). */
static unsigned char ust;
static unsigned char uci_w(unsigned char m, unsigned char v, unsigned char fr)      /* while (status & m) == v (v 0 : != 0), at most fr frames (by the raster : the jiffy clock stands while the Ultimate menu is open) */
{
    while (((PEEK(0xDF1C) & m) == v) != !v) {
        if (PEEK(0xD012) == 250) { if (!--fr) return 1; while (PEEK(0xD012) == 250) ; }
    }
    return 0;
}
static unsigned char uci_x(unsigned n)
{
    unsigned char *b = outbuf, r = 0, f = 0, j;
    unsigned i;
    if (uci_w(0x31, 0, 60)) { POKE(0xDF1C, 4); uci_w(0x31, 0, 60); }       /* (still busy : the command aborted) */
    for (i = 0; i < n; ++i) {                   /* (the C strings are PETSCII : the letters back to ASCII for HTTP) */
        j = b[i];
        if (j >= 0x41 && j <= 0x5A) j += 0x20; else if (j >= 0xC1 && j <= 0xDA) j -= 0x80;
        POKE(0xDF1D, j);
    }
    POKE(0xDF1C, 1);
    if (uci_w(0x30, 0x10, 180)) { POKE(0xDF1C, 4); return 0; }
    while (PEEK(0xDF1C) & 0x80) { j = PEEK(0xDF1E); if (!f) { r = j; f = 1; } }
    f = 0;
    while (PEEK(0xDF1C) & 0x40) { j = PEEK(0xDF1F); if (!f) { ust = j; f = 1; } }
    POKE(0xDF1C, 2);
    return r;
}
static const char *const ks[] = { "f1", "s", "s", "s", "s", "return", "return" };     /* (at file level : inside the function the table lands at its entry, in the same segment, and runs as code) */
static void uci_http(unsigned char verb, const char *path, unsigned char keys)
{
    char *s = (char *)outbuf + 3;
    unsigned char h, bh = 0xFF, i;
    outbuf[0] = 6; outbuf[1] = 0x10; uci_x(2);
    outbuf[1] = 0x11; outbuf[2] = verb; strcpy(s, "127.0.0.1/v1/machine:"); strcat(s, path); h = uci_x(3 + strlen(s));
    if (keys) {
        outbuf[1] = 0x13; outbuf[2] = h; strcpy(s, "Content-Type: application/json"); uci_x(3 + strlen(s));
        outbuf[1] = 0x21; outbuf[2] = 1; bh = uci_x(3);
        outbuf[1] = 0x2C; outbuf[2] = bh; strcpy(s, "{\"events\":[");
        for (i = 0; i < 7; ++i) {
            strcat(s, "{\"kind\":\"keyboard\",\"inputs\":[\""); strcat(s, ks[i]); strcat(s, "\"],\"transition\":\"tap\"}");
            if (i < 6) strcat(s, ",");
        }
        strcat(s, "]}"); uci_x(3 + strlen(s));
    }
    outbuf[1] = 0x32; outbuf[2] = h; outbuf[3] = bh; uci_x(4);
}
static void wait_j(unsigned char n) { while (n--) { while (PEEK(0xD012) != 250) ; while (PEEK(0xD012) == 250) ; } }     /* n frames by the raster (the jiffy clock stops while the Ultimate menu is open) */
static void print_flush(void)
{
    uci_http(2, "menu_button", 0);
    wait_j(60);
    uci_http(3, "input", 1);
    wait_j(150);
    uci_http(2, "menu_button", 0);

}
#pragma rodata-name (pop)
#pragma code-name (pop)
#endif

#ifdef CMDMODE
static void print_body(void)                    /* 26f-U : the B&W graphics print (the printer opened by pr_step) */
{
    print_begin();
    pg_begin("", doc_total() * PGK);
    print_graphics();
    pg_end();
    print_end();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
/* 26f-U : the text print (Text / Wide) in its own overlay (20) : overlay 2's room for the graphics ; the few helpers copied */
#pragma code-name (push, "OVERLAY20")
#pragma rodata-name (push, "OVERLAY20")

unsigned char __fastcall__ pg_line20(unsigned char k);
static void tx_send(const void *d, unsigned n)
{
    if (!print_ok || !n) return;
    cbm_write(4, d, n);
    if (cbm_k_readst() & 0x80) print_ok = 0;
}
static void tx_byte(unsigned char b)
{
    tx_send(&b, 1);
}
static unsigned char tx_more(void)
{
    dpos n;
    unsigned k;
    print_g += doclen;
    n = doc_total() - print_g;
    if (!n) return 0;
    k = n > PMAX ? PMAX : (unsigned)n;
    doc_read(text, print_g, k);
    if (k < n) {
        while (k && text[k - 1] != CR) --k;
        if (!k) k = n > PMAX ? PMAX : (unsigned)n;
    }
    doclen = k;
    return 1;
}
#define pr_send tx_send
#define pr_byte tx_byte
#define print_more tx_more
#define pg_line pg_line20
#include "prtext.h"
#undef pr_send
#undef pr_byte
#undef print_more
#undef pg_line
static void tx_body(unsigned char mode)
{
    print_win = doclen;
    reu_move(0, text, suf_end, doclen);
    win_in_reu = 1;
    print_g = 0;
    doclen = 0;
    tx_more();
    pg_begin("", doc_total() * PGK);
    print_text(mode == 2);
    pg_end();
    win_in_reu = 0;
    doclen = print_win;
    reu_move(1, text, suf_end, doclen);
}
#else
static void print_doc(unsigned char mode)
{
    dialog(5, S_MENU3);
    put_text(DLG_X + 16, DLG_ROW + 2, S_PRINTING, 0);
    led_theme(10);                              /* PNG B&W + Commodore MPS az Ultimate beallitasaiban (egy elozo szines nyomtatas utan az Epson + PNG COLOR maradt : a fekete-feher kodokat felreertette) */
    print_ok = 1;
    cbm_open(4, 4, mode ? 7 : 0, "");
    if (cbm_k_readst() & 0x80) print_ok = 0;
    if (print_ok) {
#ifdef REU
        print_begin();
        pg_begin("", doc_total() * PGK);         /* haladas a also savban */
#endif
        if (mode == 0) print_graphics(); else print_text(mode == 2);
#ifdef REU
        pg_end();
        print_end();
#endif
    }
    cbm_close(4);
    dialog_close();
    if (!print_ok) message(S_MENU3, S_NOPRINTER, 0, 0);
}
#endif
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
#ifdef REU
/* Szines nyomtatas az Ultimate virtualis nyomtatojan (PNG COLOR). Ha a dokumentumban van szin vagy RVS, a nyomtato beallitasait az
   Ultimate REST API-ja allitja at a led-modulon at (src/led.s -D PR, 63. bank), a nyomtatas pedig tintaszint valt (ESC r n).
   A grafikus mod Epson FX-80 emulaciot hasznal (8 tu = egy szovegsor : nincs sorok kozti atfedes), a szoveges a Commodore MPS-t. */
#ifdef CMDMODE
void pic_(void);                                /* src/prpic.s (OVERLAY4) */
void pr_pic(void) { ovl_load(4); pic_(); ovl_load(13); }       /* (its strips : pg_k, set there) */       /* (resident : OVERLAY13 calls it) */
#endif
#pragma code-name (push, "OVERLAY13")
#pragma rodata-name (push, "OVERLAY13")
static const unsigned char pcol[8] = { 0, 255, 5, 2, 1, 6, 3, 4 };      /* CTRL+1..8 -> tinta : fekete, (feher : nincs), narancs, cian, magenta, zold, viola, sarga */
static const unsigned char init[5] = { 27, '@', 27, '3', 24 };      /* reset ; sortav 24/216" = 8/72" (fajl szinten : a fuggvenyen beluli adat a kod elejere kerulne) */
static void c_send(const void *d, unsigned n)
{
    if (!print_ok || !n) return;
    cbm_write(4, d, n);
    if (cbm_k_readst() & 0x80) print_ok = 0;
}
static void c_byte(unsigned char b) { c_send(&b, 1); }
static void c_ink(unsigned char c)
{
    unsigned char b[3];
    b[0] = 27; b[1] = 'r'; b[2] = c;
    c_send(b, 3);
}
unsigned char __fastcall__ c_pc(unsigned char st) { return (st & 0x40) ? pcol[(st >> 3) & 7] : 0; }
static unsigned char c_more(void)
{
    dpos n;
    unsigned k;
    print_g += doclen;
    n = doc_total() - print_g;
    if (!n) return 0;
    k = n > PMAX ? PMAX : (unsigned)n;
    doc_read(text, print_g, k);
    if (k < n) {
        while (k && text[k - 1] != CR) --k;
        if (!k) k = n > PMAX ? PMAX : (unsigned)n;
    }
    doclen = k;
    return 1;
}
static void c_begin(void)
{
    print_win = doclen;
    reu_move(0, text, suf_end, doclen);
    win_in_reu = 1;
    print_g = 0;
    doclen = 0;
    c_more();
}
static void c_end(void)
{
    win_in_reu = 0;
    doclen = print_win;
    reu_move(1, text, suf_end, doclen);
}
static unsigned char c_color_doc(void)
{
    unsigned p;
    unsigned char found = 0;
    if (PEEK(0xDF1D) != 0xC9) return 0;         /* csak Ultimate (UCI) : valodi nyomtatonak nem kuldunk Epson-kodokat */
    c_begin();
    do {
        for (p = 0; p < doclen; ++p) {
            if (text[p] == IMG_C || (IS_MARK(text[p]) && (STATE(text[p]) & 0xC0))) { found = 1; break; }     /* (a picture : in colour too) */
        }
    } while (!found && c_more());
    c_end();
    return found;
}
static void c_graphics(void)
{
    unsigned p = 0, n, q, x, k, i, e;
    unsigned char r, c, st = 0, pc, cur = 0, m, b, hdr[4], g;
    unsigned char *cc = (unsigned char *)rows, *db = (unsigned char *)rows + 480;
    c_send(init, 5);
    c_ink(0);
    wrap_width = PRINT_W;
    PA_INIT();
    while (print_ok && !(PEEK(0x91) == 0x7F)) {
        n = next_line(p, st);
        pg_add(PGB(n - p));
        PA_LINE(q, e, m, 1, c);
        memset(strip, 0, PRINT_CARDS * 8);
        memset(cc, 0xFE, PRINT_CARDS * 8);
        gbase = (unsigned)strip;
        x = PRINT_LEFT + PA_OFF;
        q = pr_spec13(p);                       /* 26f-U : a table line, a picture */
        k = 1;                                  /* (a picture : two lines a screen line at most) */
        if (pr_pict) { for (i = p; text[i] != 0x0A; ++i) ; k = (text[i + 2] - 0x20) * 2; }
        g = pg_line13((unsigned char)k);
        if (pg_stop) break;
        if (g & 2) {                            /* the page's end : the paper on to the next one (ESC J n : n/216") */
            for (e = PG_ROWS - 24 * pg_prev; e; e -= hdr[2]) {
                hdr[0] = 27; hdr[1] = 'J'; hdr[2] = e > 255 ? 255 : (unsigned char)e;
                c_send(hdr, 3);
            }
        }
        if (!(g & 1)) {                         /* not on a chosen page */
            if (pr_pict) { pr_pict = 0; n = q - 1; }
            else if (q) n = q - 1;
            else { PA_END(); st = next_style; }
        } else
        if (pr_pict) {
            pr_pic();                           /* (text[] was its work area ; OVERLAY13 fresh : pr_pict 0) */
            doc_read(text, print_g, doclen);
            cur = 255;
            n = q - 1;
            pg_l = pg_l - (unsigned char)k + pg_k;     /* (its real strips) */
        } else {
        if (q) n = q - 1;
        else for (q = p; q < n; ++q) {
            c = text[q];
            if (IS_MARK(c)) { st = STATE(c); continue; }
            if (c < ' ') continue;
            gch = c;
            gstyle = st & 7;
            gx = x;
            draw_glyph();
            pc = c_pc(st);
            e = x + CW(c, st);
            if (e > PRINT_CARDS * 8) e = PRINT_CARDS * 8;
            if (c != ' ' || (st & 0x80) || pc == 255) {
                for (k = x; k < e; ++k) {
                    m = (unsigned char)(0x80 >> (k & 7));
                    for (r = 0; r < 8; ++r) {
                        if (st & 0x80) strip[(k >> 3) * 8 + r] ^= m;       /* RVS : a betu a savban lyuk */
                        if (pc == 255) strip[(k >> 3) * 8 + r] &= (unsigned char)~m;      /* feher : nem nyomtat */
                    }
                    if (pc != 255) cc[k] = pc;
                }
            }
            x = e;
            PA_ADD();
        }
        PA_END();
        st = next_style;
        for (k = 0, c = 0; k < PRINT_CARDS * 8; ++k) {            /* ures oszlop : az elozo tinta */
            if (cc[k] == 0xFE) cc[k] = c; else c = cc[k];
        }
        for (k = 0; k < PRINT_CARDS * 8; k = i) {
            for (i = k; i < PRINT_CARDS * 8 && cc[i] == cc[k]; ++i) ;
            if (cc[k] != cur) { c_ink(cc[k]); cur = cc[k]; }
            hdr[0] = 27; hdr[1] = 'K'; hdr[2] = (unsigned char)(i - k); hdr[3] = (unsigned char)((i - k) >> 8);
            c_send(hdr, 4);
            for (q = k; q < i; ) {
                for (e = 0; e < 256 && q < i; ++e, ++q) {
                    m = (unsigned char)(0x80 >> (q & 7));
                    b = 0;
                    for (r = 0; r < 8; ++r) if (strip[(q >> 3) * 8 + r] & m) b |= (unsigned char)(0x80 >> r);
                    db[e] = b;
                }
                c_send(db, e);
            }
        }
        c_byte(CR);
        c_byte(10);
        }
        if (n >= doclen) {
            if (!c_more()) break;
            p = 0;
        } else p = n;
    }
    wrap_width = TEXT_W;
    c_ink(0);
    c_byte(27); c_byte('@');
}
static void c_body(void)                        /* (26f-U : graphics only ; the printer opened by pr_open) */
{
    c_begin();
    pg_begin("", doc_total() * PGK);
    c_graphics();
    pg_end();
    c_end();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static unsigned char pr_col, pr_mode, pr_st, pa_f;      /* 26f-U : the print's state (print_run, pr_step, pr_key) */
static unsigned pa_x, pa_a, pa_b, pa_mid;
#pragma code-name (push, "OVERLAY18")
#pragma rodata-name (push, "OVERLAY18")
static const char pa_cnt[] = "Counting the pages...";
static const char pa_title[] = "Select pages to print";
/* 26f-U : the print, a step at a time (print_run loads the overlay it names) : the pages counted (pg_dry : nothing sent),
   the dialog (19 : drawn, then 14 : its keys), the pages asked for printed ; 0 : done. The printer opened for each pass (the counting one : the
   Ultimate's printer settings left). */
static unsigned char pr_step(void)
{
    if (pr_st & 1) {                            /* 1 : counted, 3 : printed : the printer closed */
        font_load(1);                           /* (the classic's own small font again) */
        cbm_close(4);
        dialog_close();
        if (!print_ok) message(S_MENU3, S_NOPRINTER, 0, 0);
        else if (pr_st == 1 && !stop_pressed()) {         /* the dialog : the pages to print */
            pr_st = 2;
            pa_a = 1; pa_b = pg_n; pa_f = 1;
            dialog(10, pa_title);
            button(BTN_OK_X, DLG_ROW + 7, S_MENU3);
            button(BTN_CANCEL_X, DLG_ROW + 7, S_CANCEL);
            return 19;
        }
        pr_st = 0;
        nopad = 0;
        return 0;
    }
    if (pr_st == 2) return 19;                  /* a key in the dialog (pr_key) : drawn again */
    if (pr_st & 4) {                            /* 4 : print, 6 : cancel */
        dialog_close();
        if (pr_st == 6) { pr_st = 0; nopad = 0; return 0; }
        pg_from = pa_a; pg_to = pa_b;
        pg_dry = 0;
        pr_st = 3;
    } else {
        nopad = 1;
        pg_lpp = pr_mode ? 60 : 88;
        pg_dry = 1;
        pg_to = 0xFFFF;
        pr_st = 1;
    }
    pg_n = 1; pg_l = 0; pg_r = 0; pg_any = 0; pg_stop = 0;
    dialog(5, S_MENU3);
    put_text(DLG_X + 16, DLG_ROW + 2, pg_dry ? pa_cnt : (const char *)S_PRINTING, 0);
    if (!pg_dry) led_theme(pr_col ? 8 : 10);   /* PNG COLOR + Epson / PNG B&W + Commodore MPS az Ultimate beallitasaiban */
    print_ok = 1;
    cbm_open(4, 4, pr_mode ? 7 : 0, "");
    if (cbm_k_readst() & 0x80) { print_ok = 0; return pr_step(); }
    if (!pr_mode) {                             /* graphics : the editor's font (Prefs : small / big, fixed width ; its record +3 bits 0-1) */
        mb_raw(1, outbuf, 0x0302E3UL, 1);
        font_load(outbuf[0] & 1);
        if (outbuf[0] & 2) font_fix();
    }
    return pr_mode ? 20 : pr_col ? 13 : 2;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY14")
#pragma rodata-name (push, "OVERLAY14")
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY19")
#pragma rodata-name (push, "OVERLAY19")
static const char pa_from[] = "FROM: ";
static const char pa_to[] = "   ->   TO: ";
static const char pa_of[] = "   (of ";
static const char pa_par[] = ")";
static const char pa_t[] = "Time needed: ";
static const char pa_sec[] = " sec";
static const char pa_min[] = " min";
static const char pa_k1[] = "left/right: from/to";
static const char pa_k2[] = "up/down: -/+";
static void pa_put(unsigned char row, const char *s, unsigned n, unsigned char st)     /* a text, a number after it */
{
    pa_x = put_text(pa_x, DLG_ROW + row, s, 0);
    utoa_simple((char *)outbuf, n);
    pa_x = put_text(pa_x, DLG_ROW + row, (char *)outbuf, st);
}
static void pa_draw(void)              /* the pages chosen (the one changed by the cursor keys bold, underlined), the time */
{
    unsigned t;
    unsigned char i;
    clear_cells(DLG_ROW + 2, DLG_X + 8, DLG_W - 16);
    clear_cells(DLG_ROW + 4, DLG_X + 8, 120);
    pa_x = DLG_X + 16; pa_put(2, pa_from, pa_a, pa_f ? 0 : BOLD | UNDERLINE);
    pa_mid = pa_x + 8;                          /* a click right of it : TO */
    pa_put(2, pa_to, pa_b, pa_f ? BOLD | UNDERLINE : 0); pa_put(2, pa_of, pg_n, 0); put_text(pa_x, DLG_ROW + 2, pa_par, 0);
    t = (pa_b - pa_a + 1) * pg_lpp / 10 * (pr_mode ? 1 : pr_col ? 11 : 10) + 4;     /* full pages : tenths of a second a line */
    i = t >= 120;
    pa_x = DLG_X + 16; pa_put(4, pa_t, i ? (t + 30) / 60 : t, 0);      /* the time left, the keys right */
    put_text(pa_x, DLG_ROW + 4, i ? pa_min : pa_sec, 0);
    put_text(DLG_X + 144, DLG_ROW + 4, pa_k1, 0);
    put_text(DLG_X + 144, DLG_ROW + 5, pa_k2, 0);
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY14")
#pragma rodata-name (push, "OVERLAY14")
/* 26f-U : the print dialog's keys and buttons (pa_draw draws it) : pr_st 2 a change, 4 print, 6 cancel */
static void pr_key(void)
{
    do {
        poll_mouse();
        key = read_key();
        if (key == CR || on_button(BTN_OK_X, DLG_ROW + 7)) { pr_st = 4; return; }
        if (key == 3 || on_button(BTN_CANCEL_X, DLG_ROW + 7)) { pr_st = 6; return; }
        if (clicked && mouse_y / 8 == DLG_ROW + 2) { pa_f = mouse_x >= pa_mid; return; }     /* FROM or TO clicked */
    } while (!key);
    if (key == 0x1D) pa_f = 1;                  /* right : TO, left : FROM ; down : a page more, up : a page less */
    else if (key == 0x9D) pa_f = 0;
    else if (key == 0x11) { if (pa_f) { if (pa_b < pg_n) ++pa_b; } else if (pa_a < pa_b) ++pa_a; }
    else if (key == 0x91) { if (pa_f) { if (pa_b > pa_a) --pa_b; } else if (pa_a > 1) --pa_a; }
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void print_run(unsigned char mode)       /* a nyomtatas az aktualis betukeszlettel tordel es rajzol, szoveg-nyujtas nelkul */
{
    unsigned char e;
    ovl_load(13);
    pr_col = mode == 0 && c_color_doc();
    pr_mode = mode;
    for (;;) {
        ovl_load(18);
        e = pr_step();
        if (!e) break;
        ovl_load(e);
        if (e == 19) { pa_draw(); ovl_load(14); pr_key(); }
        else if (e == 13) c_body();
        else if (e == 20) tx_body(pr_mode); else print_body();
    }
    if (pg_any) { ovl_load(7); print_flush(); }        /* the last page out */
}
#else
static void print_run(unsigned char mode) { ovl_load(2); print_doc(mode); }
#endif
#else
#define print_run print_doc
#endif

/* ------------------------------------------------------------------ */
/* Edition                                                             */

static void set_selection(unsigned new_anchor, unsigned new_cursor)
{
    unsigned a = sel_lo(), b = sel_hi(), la, lb;
#ifdef REU
    if (new_anchor != NOSEL && new_anchor != anchor) agl = win_base + new_anchor;
#endif
    anchor = new_anchor;
    cursor = new_cursor;
    sel_hide = 0;
    if (sel_lo() < a) a = sel_lo();
    if (sel_hi() > b) b = sel_hi();
    la = line_of(a);
    lb = line_of(b);
    place_cursor();
    draw_lines(la, lb);
    draw_status();
}

static void clear_selection(void)
{
    if (anchor != NOSEL) set_selection(NOSEL, cursor);
}

static unsigned char has_selection(void)
{
#ifdef REU
    return anchor != NOSEL && agl != win_base + cursor;
#else
    return anchor != NOSEL && anchor != cursor;
#endif
}

/* Supprime [a, b) en gardant le style du texte qui suit. */
static void delete_range(unsigned a, unsigned b)
{
    unsigned char after, mark;
    a = canonical(a);
    if (a >= b) return;
    after = style_before(b);
    mark = MARK(after);
    anchor = NOSEL;
    cursor = a;
    if (after != style_before(a) && b < doclen && !IS_MARK(text[b])) replace(a, b, &mark, 1, 0);
    else replace(a, b, 0, 0, 0);
}

static unsigned char delete_selection(void)
{
    if (!has_selection()) { anchor = NOSEL; return 1; }
#ifdef REU
    if (!sel_in_window()) return bdel();        /* selection plus grande que la fenetre */
#endif
    delete_range(sel_lo(), sel_hi());
    return 1;
}

#ifdef CMDMODE
static void insert_char(unsigned char c) { (void)c; }                 /* parancs-mod : a szerkesztest a Upic vegzi */
#else
static void insert_char(unsigned char c)
{
    unsigned char seq[3], n = 0, here;
    unsigned p, b;
    if (!delete_selection()) return;
    p = b = cursor;
#ifdef HUN
    if (overwrite && p < doclen && !IS_MARK(text[p]) && text[p] != CR) b = p + 1;   /* ecrase le caractere suivant */
#endif
    here = style_before(p);
    if (style != here) seq[n++] = MARK(style);
    seq[n++] = c;
    if (style != here && b < doclen && !IS_MARK(text[b])) seq[n++] = MARK(here);
    cursor = p + (style != here ? 2 : 1);
    if (!replace(p, b, seq, n, 0)) cursor = p;
#ifdef REU
    else if (c == CR) cursor = canonical(cursor);       /* Enter : a kovetkezo bekezdes igazitas-jele moge */
#endif
}
#endif

static void delete_before(void)
{
    if (has_selection()) { delete_selection(); return; }
    anchor = NOSEL;
    if (cursor > 1 && canonical(cursor - 1) == cursor) { delete_range(cursor - 2, cursor); return; }     /* igazitas-jel mogott : a CR es a jel torlodik (osszefuzes) */
    if (cursor) delete_range(cursor - 1, cursor);
}

#ifdef REU
/* Presse-papiers dans le REU (jusqu'a 256 Ko ; sans REU, dans CLIP) et selection de toute la longueur du
   document. Tout ce bloc est dans l'overlay 5 ; les versions residentes le chargent. */
#pragma code-name (push, "OVERLAY5")
#pragma rodata-name (push, "OVERLAY5")
/* Style en vigueur a la position globale p. */
static unsigned char style_g(dpos p)
{
    if (p >= win_base && p <= win_base + doclen) return style_before((unsigned)(p - win_base));
    note_marks(text, doclen, win_base);
    return style_at(p);
}

/* n octets du presse-papiers a partir de off, vers/depuis buf. */
static void clip_io(unsigned char fetch, unsigned char *buf, dpos off, unsigned n)
{
    if (reu_on) reu_move(fetch, buf, c_base + off, n);
    else {
        io_hide();
        if (fetch) memcpy(buf, CLIP + (unsigned)off, n); else memcpy(CLIP + (unsigned)off, buf, n);
        io_show();
    }
}

/* Redessine apres une operation en bloc. */
static void blk_end(unsigned pos)
{
    unsigned k;
    quiet = 0;
    cursor = pos;
    anchor = NOSEL;
    layout_all();
    k = line_of(cursor);
    if (k < top || k >= top + VISIBLE) top = k > 4 ? k - 4 : 0;
    style = style_before(cursor);
    draw_text_area();
    place_cursor();
    draw_status();
}

static unsigned char copy_(void)
{
    static dpos lo, hi, g;
    static unsigned m;
    if (!has_selection()) return 0;
    lo = sel_lo_g();
    hi = sel_hi_g();
    if (hi - lo > c_cap) { message(S_COPY, S_CLIPFULL, 0, 0); return 0; }
    clip_st = style_g(lo);
    clip_end = style_g(hi);
    for (g = lo; g < hi; g += m) {
        m = hi - g > 256 ? 256 : (unsigned)(hi - g);
        doc_read(fbuf, g, m);
        if (g == lo) clip_m0 = IS_MARK(fbuf[0]);
        clip_io(0, fbuf, g - lo, m);
    }
    cliplen = hi - lo;
    return 1;
}

/* Une operation en bloc doit tenir en entier dans le journal : sinon l'historique repart de zero avant, et
   si elle depasse tout le journal, elle ne s'annule pas (jr_off). Renvoie 1 dans ce dernier cas. */
static unsigned char blk_room(dpos need)
{
    if (jr_len + need + 700 > u_cap || rl + need > u_cap || jr_n + 64u > l_max) { jr_ok = 0; jr_clear(); }
    if (need + 700 > u_cap) { jr_off = 1; return 1; }
    return 0;
}

/* Supprime la selection globale, fenetre apres fenetre. Renvoie 0 si on a renonce. */
static unsigned char bdel_(void)
{
    static dpos lo, hi, g, n;
    static unsigned d, ua;
    static unsigned char s0, s1, mark, own, first, noundo;
    lo = sel_lo_g();
    hi = sel_hi_g();
    if (hi - lo > u_cap && !message(S_BIGDEL, S_BIGDEL1, S_BIGDEL2, 1)) return 0;
    own = !jr_blk;
    if (own) { jr_blk = 2; noundo = blk_room(hi - lo); }
    s0 = style_g(lo);
    s1 = style_g(hi);
    quiet = 1;
    g = lo;
    n = hi - lo;
    first = 1;
    while (n) {
        if (g < win_base || g >= win_base + doclen) relocate(para_start(g > 400 ? g - 400 : 0));
        ua = (unsigned)(g - win_base);
        if (g < win_base || ua >= doclen) break;
        if (first) { first = 0; while (ua && IS_MARK(text[ua - 1])) { --ua; --g; ++n; } }
        d = doclen - ua;
        if (d > n) d = (unsigned)n;
        if (!replace(ua, ua + d, 0, 0, 0)) break;
        n -= d;
    }
    if (g < win_base || g > win_base + doclen) relocate(para_start(g > 400 ? g - 400 : 0));
    ua = (unsigned)(g - win_base);
    if (s0 != s1 && ua < doclen && !IS_MARK(text[ua])) { mark = MARK(s1); replace(ua, ua, &mark, 1, 0); }
    anchor = NOSEL;
    cursor = ua;
    if (own) { jr_blk = 0; jr_off = 0; blk_end(ua); }
    return 1;
}

static void cut_(void)
{
    if (copy_()) delete_selection();
}

static void paste_(void)
{
    static dpos pg, ra, left;
    static unsigned m, ua;
    static unsigned char here, f, pre, skip, mark, noundo;
    if (!cliplen) return;
    jr_blk = 2;
    noundo = blk_room(cliplen + (has_selection() ? sel_hi_g() - sel_lo_g() : 0));
    if (!delete_selection()) { jr_blk = 0; jr_off = 0; return; }
    quiet = 1;
    here = style_before(cursor);
    clip_io(1, &f, 0, 1);
    skip = 0;
    pre = 0;
    if (IS_MARK(f)) { if (f == MARK(here)) skip = 1; } else if (clip_st != here) pre = 1;
    pg = win_base + cursor;
    if (pre) { mark = MARK(clip_st); replace(cursor, cursor, &mark, 1, 0); ++pg; }
    ra = skip;
    left = cliplen - skip;
    while (left) {
        m = left > 400 ? 400 : (unsigned)left;
        if (MAXDOC - doclen < ROOM + 400 || pg < win_base || pg > win_base + doclen)
            relocate(para_start(pg > 400 ? pg - 400 : 0));      /* avant de lire le morceau : para_start se sert d'outbuf */
        clip_io(1, outbuf, ra, m);
        ua = (unsigned)(pg - win_base);
        if (pg < win_base || ua > doclen || !replace(ua, ua, outbuf, m, 0)) break;
        pg += m;
        ra += m;
        left -= m;
    }
    ua = (unsigned)(pg - win_base);
    if (clip_end != here && ua < doclen && !IS_MARK(text[ua])) {
        mark = MARK(here);
        replace(ua, ua, &mark, 1, 0);
    }
    jr_blk = 0;
    jr_off = 0;
    blk_end(ua);
}

static void select_all_(void)
{
    static dpos tot;
    unsigned k;
    tot = doc_total();
    if (!tot) return;
    if (reu_on) relocate(para_start(tot > 400 ? tot - 400 : 0));    /* la fin du document dans la fenetre */
    if (win_base + doclen < tot) tot = win_base + doclen;       /* paragraphe trop long : jusqu'au bout de la fenetre */
    agl = 0;
    anchor = 0;
    cursor = (unsigned)(tot - win_base);
    anchor_fix();
    k = line_of(cursor);
    top = k >= VISIBLE ? k - VISIBLE + 1 : 0;
    draw_text_area();
    place_cursor();
    draw_status();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static unsigned char bdel(void) { ovl_load(5); return bdel_(); }
static void copy_selection(void) { ovl_load(5); copy_(); }
static void cut_selection(void) { ovl_load(5); cut_(); }
static void paste(void) { ovl_load(5); paste_(); }
static void select_all(void) { ovl_load(5); select_all_(); }
#else
/* Presse-papiers : marqueur du style de depart, puis le texte et ses marqueurs. */
static void copy_selection(void)
{
    unsigned a = sel_lo(), n = sel_hi() - a;
    unsigned char st, k;
    if (!has_selection()) return;
    if (n + 1 > CLIPMAX) { message(S_COPY, S_CLIPFULL, 0, 0); return; }
    st = style_before(a);
    k = IS_MARK(text[a]) ? 0 : 1;               /* la selection commence-t-elle par un marqueur ? */
    io_hide();
    CLIP[0] = MARK(st);
    memcpy(CLIP + k, &text[a], n);
    io_show();
    cliplen = n + k;
}

static void cut_selection(void)
{
    unsigned n = sel_hi() - sel_lo();
    if (!has_selection()) return;
    copy_selection();
    if (cliplen >= n) delete_selection();
}

static void paste(void)
{
    unsigned p, k;
    unsigned char here, last = 0, mark, c;
    if (!cliplen) return;
    delete_selection();
    p = cursor;
    here = style_before(p);
    io_hide();
    for (k = 0; k < cliplen; ++k) { c = CLIP[k]; if (IS_MARK(c)) last = STATE(c); }
    io_show();
    /* le marqueur de depart est inutile s'il repete le style du point d'insertion */
    k = 0;
    io_hide();
    if (CLIP[0] == MARK(here)) k = 1;
    io_show();
    if (!replace(p, p, CLIP + k, cliplen - k, 1)) return;
    cursor = p + cliplen - k;
    if (last != here && cursor < doclen && !IS_MARK(text[cursor])) {
        mark = MARK(here);
        k = cursor;
        replace(k, k, &mark, 1, 0);
        cursor = k;
    }
}

#endif

/* Style : sur la selection s'il y en a une, sinon pour la frappe. bit = 0 : normal.
   La selection et la suite du texte sont deplacees en haut du tampon, puis la
   selection est reecrite en un seul passage avec ses nouveaux marqueurs. */
#ifdef REU
/* apply_style est dans l'overlay 12 (il libere de la RAM) ; la version residente le charge d'abord. */
#pragma code-name (push, "OVERLAY12")
#pragma rodata-name (push, "OVERLAY12")
#define APPLY_STYLE apply_style_ov
#else
#define APPLY_STYLE apply_style
#endif
static void APPLY_STYLE(unsigned char bit)
{
    unsigned a, b, w, sel_end, need = 0;
    unsigned char all, every = 1, old_st, start_st, emitted, want, c, k, one = 0;
    unsigned char *q, *end, *rd;
    unsigned char rvs_off = (bit == 0x20), col, cval;
    unsigned first;
    if (rvs_off) bit = 0x80;                    /* RVS ki : 0x20, RVS be : 0x80 (sosem kapcsol) */
    col = bit & 0x40;
    cval = (unsigned char)(0x40 | ((bit & 7) << 3));     /* szin : 0x40 | 0..7 ; allapot-bitek : 0x40 | szin << 3 ; RVS : 0x80 */
#define NEWST(o) (col ? (unsigned char)(((o) & 0x87) | (every ? 0 : cval)) : !bit ? 0 : every ? (unsigned char)((o) & ~bit) : (unsigned char)((o) | bit))
    if (!has_selection()) {
        if (bit) {                              /* kijeloles nelkul : a kurzor alatti karakter (ha nincs, az elotte levo) valt */
            a = cursor;
            while (a < doclen && IS_MARK(text[a])) ++a;
            if (a < doclen && text[a] != CR) { one = 1; b = a + 1; a = cursor; }       /* a kurzor es a karakter kozti jelolok a kijeloleshez tartoznak */
            else {
                a = cursor;
                while (a && IS_MARK(text[a - 1])) --a;
                if (a && text[a - 1] != CR) { one = 2; b = a; --a; }
            }
        }
        if (!one) {
            if (col) style = (unsigned char)((style & 0x87) | ((style & 0x78) == cval ? 0 : cval)); else if (bit == 0x80) style = rvs_off ? (unsigned char)(style & 0x7F) : (unsigned char)(style | 0x80); else if (bit) style ^= bit; else style = 0;
            if (style & 0x80) style &= ~6;
            draw_status();
            return;
        }
    } else {
#ifdef REU
        if (!sel_in_window()) { message(S_BIGSEL, S_BIGSEL1, 0, 0); return; }
#endif
        a = sel_lo();
        b = sel_hi();
    }
    start_st = old_st = style_before(a);
    end = &text[b];
    for (q = &text[a]; q < end; ++q) {
        c = *q;
        if (IS_MARK(c)) old_st = STATE(c); else if (!(col ? (old_st & 0x78) == cval : old_st & bit)) { every = 0; break; }
    }
    if (bit == 0x80) every = rvs_off;           /* RVS be : sosem veszi le ; RVS ki : mindig leveszi */
    /* marqueurs a ajouter, pour verifier la place avant de toucher au texte */
    emitted = old_st = start_st;
    for (q = &text[a]; q < end; ++q) {
        c = *q;
        if (IS_MARK(c)) { old_st = STATE(c); continue; }
        want = NEWST(old_st);
        if (want & 0x80) want &= ~6;               /* inverz : csak a felkover marad */
        if (want != emitted) { ++need; emitted = want; }
    }
    if (doclen + need + 1 > MAXDOC) { message(S_FULL, 0, 0, 0); return; }
    /* selection et suite en haut du tampon, puis reecriture en un passage */
#ifdef REU
    jr_rem(a, b - a);
#endif
    rd = &text[MAXDOC - (doclen - a)];
    fmove((unsigned)rd, (unsigned)&text[a], doclen - a);
    end = rd + (b - a);
    q = &text[a];
    emitted = old_st = start_st;
    for (; rd < end; ++rd) {
        c = *rd;
        if (IS_MARK(c)) { old_st = STATE(c); continue; }
        want = NEWST(old_st);
        if (want & 0x80) want &= ~6;
        if (want != emitted) { *q++ = MARK(want); emitted = want; }
        *q++ = c;
    }
    sel_end = (unsigned)(q - text);
    if (emitted != old_st && end < &text[MAXDOC] && !IS_MARK(*end)) *q++ = MARK(old_st);
    w = (unsigned)(q - text);
    fmove((unsigned)q, (unsigned)end, (unsigned)(&text[MAXDOC] - end));
    doclen = w + (unsigned)(&text[MAXDOC] - end);
    dirty = 1;
#ifdef REU
    ix_inv();
    jr_log(a, b - a, w - a);
#endif
    anchor = a;
#ifdef REU
    agl = win_base + a;
#endif
    cursor = sel_end;
    if (one) { anchor = NOSEL; if (one == 1) cursor = a; }      /* egy karakter : nincs kijeloles, a kurzor marad */
    first = relayout(a, b, w, &all);
    if (!all && relayout_last < line_of(sel_end)) relayout_last = line_of(sel_end);
    refresh_after(first, all);
    style = style_before(cursor + (IS_MARK(text[cursor]) ? 1 : 0));     /* a B / I / U jelzo a kurzor alatti karakter stilusat mutatja */
    draw_status();
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void apply_style(unsigned char bit) { ovl_load(12); apply_style_ov(bit); }
#endif

#ifdef REU
static void fr_do_(unsigned char a);
static void fr_do_(unsigned char a);
static unsigned char fr_ui_(void);
static unsigned char fr_f;                      /* melyik sor aktiv : 0 keres, 1 csere */
static void frx(unsigned char a) { ovl_load(16); fr_do_(a); }       /* 0 : Find next, 1..3 : az ablak gombjai */
#define find_next() frx(0)
static void find_dialog(void)                   /* az ablak (OVL19) es a muveletek (OVL16) kozott a rezidens ciklus kozvetit */
{
    unsigned char a;
    fr_f = 0;
    while ((ovl_load(19), a = fr_ui_()) != 0) { frx(a); fr_f = a == 2; }
}
#else
static unsigned char lower(unsigned char c)
{
    return (c >= 'A' && c <= 'Z') ? c + 32 : c;
}
/* Recherche sans tenir compte des majuscules ni des marqueurs de style. */
static void find_next(void)
{
    unsigned char len = (unsigned char)strlen((char *)findtext), k;
    unsigned start = has_selection() ? sel_hi() : cursor, p, q, tries;
    if (!len) return;
    p = start;
    for (tries = 0; tries <= doclen; ++tries, ++p) {
        if (p >= doclen) p = 0;
        if (IS_MARK(text[p])) continue;
        for (k = 0, q = p; k < len && q < doclen; ++q) {
            if (IS_MARK(text[q])) continue;
            if (lower(text[q]) != lower(findtext[k])) break;
            ++k;
        }
        if (k == len) {
            set_selection(p, q);
            return;
        }
    }
    message(S_FIND, S_NOTFOUND, 0, 0);
}
static void find_dialog(void)
{
    if (ask_text(S_FIND, S_FINDWHAT, (char *)findtext, 22, 0)) find_next();
}
#endif

#ifdef RTF
/* A CTRL+1..8 szinek RGB erteke (az RTF szintablajahoz es a legkozelebbi szin keresesehez) : fekete, feher, piros, cian, lila, zold, kek, sarga */
static const unsigned char rpal[8][3] = {
    {0, 0, 0}, {255, 255, 255}, {104, 55, 43}, {112, 164, 178}, {111, 61, 134}, {88, 141, 67}, {53, 40, 121}, {184, 199, 111}
};
/* ------------------------------------------------------------------ */
/* RTF : lecture en flux (nouveau document) et ecriture                */
/* Tout ce bloc (code et constantes) est dans l'overlay 1. */
#pragma code-name (push, "OVERLAY1")
#pragma rodata-name (push, "OVERLAY1")

/* Unicode des codes internes 128 a 189 (voir font_map.txt). (26f-U : resident, the room of OVERLAY1 : the RTF tables) */
#pragma rodata-name (push, "RODATA")
static const unsigned ucode[62] = {
    0xE0, 0xE2, 0xE4, 0xE7, 0xE9, 0xE8, 0xEA, 0xEB, 0xEE, 0xEF, 0xF4, 0xF6, 0xF9, 0xFB, 0xFC,
    0xC0, 0xC2, 0xC7, 0xC9, 0xC8, 0xCA, 0xCB, 0xCE, 0xCF, 0xD4, 0xD9, 0xDB, 0xDC,
    0x153, 0x152, 0xAB, 0xBB, 0xB0, 0x20AC, 0xE6, 0xF8, 0xE5, 0xC6, 0xD8, 0xC5,
    0xE1, 0xC1, 0xED, 0xCD, 0xF3, 0xD3, 0xFA, 0xDA, 0x151, 0x150, 0x171, 0x170, 0xD6, 0x2190,
    0x201E, 0x201D, 0x201C, 0x2018, 0x2019, 0x2013, 0x2014, 0x2022
};
#pragma rodata-name (pop)
/* Windows-1252, octets 0x80 a 0x9F. */
static const unsigned cp1252_hi[32] = {
    0x20AC, '?', ',', 'f', 0x201E, 0x2026, '+', '+', '^', '%', 'S', '<', 0x152, '?', 'Z', '?',
    '?', 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, '~', 'T', 's', '>', 0x153, '?', 'z', 'Y'
};

static unsigned char rtf_code(unsigned u)
{
    unsigned char i;
    if (u < 128) return u < 32 ? ' ' : (unsigned char)u;
    for (i = 0; i < sizeof ucode / 2; ++i) if (ucode[i] == u) return 128 + i;
    if (u == 0xA0 || u == 0x202F) return ' ';   /* (no-break spaces : Word's thousands) */
    return '?';
}

static unsigned char ral, rnewp;
static unsigned char rcur, remit, rdepth, rfirst, rst, rlen, rneg, rhas, rhex, rskip, ruc, rfull;
static unsigned rnum, rcp;                      /* rcp : \ansicpg (1250 : a Windows-1250 ekezetes betui, ő ű) */
static unsigned char rstack[24], rstack2[24], rword[8];
static unsigned char rcol, rhl, rctbl, rcn, rseen, rctab[32], rrgb[3];     /* szin (0 nincs, 1..8 : rpal+1), kiemeles, szintabla */
#ifdef CMDMODE
#endif

static void r_flush(void)
{
    reu_move(0, text, win_base, doclen);
    win_base += doclen;
    doclen = 0;
}

static dpos rlim, spos;                         /* limite du texte converti (SD : debut du fichier copie dans le REU) ; position de lecture */

static void r_emit(unsigned char c)
{
    if (doclen >= MAXDOC - 1000u) r_flush();
    if (win_base + doclen + 4096 >= rlim) { rfull = 1; return; }
    text[doclen++] = c;
}

#ifdef CMDMODE
/* 26f-U : an RTF table (\trowd \cellx.. then \intbl cell text \cell .. \row) -> the Upic table : a border line
   ($BE, $20 + n, $20 + the widths in 76 units, proportional to \cellx), each row one content line ($BF piece $BF ..)
   then a border line ; the Upic rewraps a row when it is edited. */
static unsigned char rtn, rtc, rto, rtin, rtb, rtp;
static dpos tls[24];                            /* (tbl_rtf's line starts ; while an RTF is read : its Central European fonts) */
#define RCE ((unsigned *)tls)
static unsigned rfn;                            /* the last \f */
static unsigned char rce;                       /* how many in RCE */
static unsigned char rfld, rfd;                 /* \fldinst : 2 its start, 3 a formula, 7 its switches, 4 ignored, 1 a formula ended (its result follows) ; its depth */
static void t_bord(void)                        /* (equal widths : 76 / n, the last the rest) */
{
    unsigned char i, n = rtn ? rtn : 1;
    r_emit(0xBE);
    r_emit(0x20 + n);
    for (i = 1; i < n; ++i) r_emit(0x20 + 76 / n);
    r_emit(0x20 + 76 - (n - 1) * (76 / n));
    r_emit(CR);
}
static void t_open(void)
{
    if (rtb != 2 || rtn != rtp) {               /* a new table (another column count : an empty line between) */
        if (rtb == 2 || !rnewp) r_emit(CR);
        t_bord();
        rtp = rtn;
    }
    r_emit(0xBF);
    rto = 1; rtc = 0; rnewp = 0; rtb = 1;
}
static void t_cell(unsigned char e)             /* \cell (e = 0) ; \row (e = 1) : the missing cells, the CR, a border */
{
    if (!rto) t_open();
    do {
        if (rtc + 1 < rtn) { r_emit(0xBF); ++rtc; }
    } while (e && rtc + 1 < rtn);
    if (e) { r_emit(CR); t_bord(); rto = 0; rtb = 2; rnewp = 1; }
}
#endif
/* Un caractere visible : saute les caracteres de repli apres \u, ignore les
   groupes de destination, insere les marqueurs de style. */
static void r_put(unsigned char c)
{
    unsigned char w;
    if (rskip) { --rskip; return; }
    if (rcur & 8) return;
#ifdef CMDMODE
    if (rfld > 1) {                             /* a field's instruction : a table formula kept up to its switches, others not */
        if (rfld == 2 && c != ' ') rfld = c == '=' && rtin ? 3 : 4;
        if (c == '\\') rfld |= 4;
        if (rfld != 3) return;
    }
    if (rtin && !rto) t_open();                 /* (a table cell's text : its row first) */
    if (rto && c == CR) c = ' ';                /* (a paragraph in a cell : a space) */
    if (rtb == 2 && !rtin) rtb = 0;
#endif
    if (rnewp) { rnewp = 0; if (ral) r_emit(ral == 1 ? AL_C : ral == 2 ? AL_R : AL_J); }
    w = rhl ? (unsigned char)(0xC0 | (rcur & 1) | ((rhl - 1) << 3)) : (unsigned char)((rcur & 7) | (rcol ? 0x40 | ((rcol - 1) << 3) : 0));     /* kiemeles = RVS a kiemeles szinevel */
    if (w != remit) {
        remit = w;
        if (win_base + doclen < first_mark) first_mark = win_base + doclen;
        r_emit(MARK(remit));
    }
    r_emit(c);
    if (c == CR) rnewp = 1;
}

static void r_uni(unsigned u)
{
    if (u == 0x2026) { r_put('.'); r_put('.'); u = '.'; }
    r_put(rtf_code(u));
}

static void r_style(unsigned char bit)
{
    if (rhas && !rnum) rcur &= ~bit; else rcur |= bit;
}

static void r_tab(void)
{
    unsigned char i;
    for (i = 0; i < 4; ++i) r_put(' ');
}

#ifdef CMDMODE
/* 26f-U : a \pict group -> the image pair in the text (its own paragraph) ; reu.s (OVERLAY1) : the hex data -> the raw area, the slot header */
static void r_pic(void)
{
    if (rnop || !img_bank || rimg == 0x7E) return;
    rcur &= ~8;                                 /* (in \*\shppict : the pair is still text) */
    if (!rnewp) r_put(CR);
    r_put(IMG_C);
    r_put(++rimg);
    r_put(0x21);                                /* the lines it takes, its width / 2 (+ $20) : the image tool writes them */
    r_put(0x21);
    rpic = rdepth;
    r_picbeg();
}
#endif

static const char r_kw[] = "b\0i\0ul\0ulnone\0plain\0ql\0pard\0qc\0qr\0qj\0cf\0cb\0highlig\0red\0green\0blue\0par\0line\0tab\0u\0uc\0ansicpg\0"
    "rdblquo\0ldblquo\0lquote\0rquote\0endash\0emdash\0bullet\0trowd\0cellx\0cell\0row\0intbl\0fldinst\0fldrslt\0f\0fcharse\0"
    /* the destinations left out (7 letters at most) */
#ifdef CMDMODE
    "pict\0nonshpp\0shprslt\0colortb\0"
#define RKD 38
#define RKC 41
#else
    "colortb\0pict\0"
#define RKD 38
#define RKC 38
#endif
    "fonttbl\0stylesh\0info\0header\0footer\0object\0footnot\0listtab\0listove\0";
#pragma code-name (push, "CODE")
static void r_cnew(void) { rseen = 0; rrgb[0] = rrgb[1] = rrgb[2] = 0; }
static unsigned char r_col(void) { return rnum < rcn ? rctab[(unsigned char)rnum] : 0; }
#pragma code-name (pop)
static void r_ign(void) { rcur |= 8; }
static void r_word(void)
{
    const char *k;
    unsigned char i, f = rfirst;
    rword[rlen] = 0;
    if (rword[4] == 'e' && rword[5] == 'r') rword[6] = 0;       /* headerl, footerr .. : header, footer */
    rfirst = 0;
    for (k = r_kw, i = 0; *k; k += strlen(k) + 1, ++i) if (!strcmp((char *)rword, k)) break;
    if (i >= RKD) {                             /* a destination to leave out (the first word of its group) */
        if (!f || !*k) return;
#ifdef CMDMODE
        if (i == RKD) r_pic();
        if (i > RKD && i < RKD + 3) rnop = rdepth;
#endif
        if (i == RKC) { rctbl = rdepth; rcn = 0; r_cnew(); }
        r_ign();
        return;
    }
    if (i >= 22 && i < 29) { r_put(i + (183 - 22)); return; }     /* ucode[55..61], in this order */
                                                                    /* (ranges here, not in the switch : the overlay is full) */
    if (i >= 13 && i < 16) { rrgb[(unsigned char)(i - 13)] = (unsigned char)rnum; rseen = 1; return; }
    if (i >= 7 && i < 10) { ral = i - 6; return; }
    if (i < 3) { r_style(1 << i); return; }                     /* BOLD, ITALIC, UNDERLINE */
    switch (i) {
    case 3: rcur &= ~UNDERLINE; break;
    case 4: rcur &= 8; rcol = rhl = 0; break;
    case 5: ral = 0; break;
    case 6: ral = 0;
#ifdef CMDMODE
        rtin = 0;
#endif
        break;
    case 10: rcol = r_col(); break;
    case 11: case 12: rhl = r_col(); break;
    case 16: case 17: r_put(CR); break;
    case 18: r_tab(); break;
    case 19: r_uni(rneg ? 0 - rnum : rnum); rskip = ruc; break;
    case 20: ruc = (unsigned char)rnum; break;
    case 21: rcp = rnum; break;
#ifdef CMDMODE
    case 29: rtn = 0; break;                                    /* \trowd : a row's cells follow (\cellx) */
    case 30: if (rtn < 10) ++rtn; break;
    case 31: t_cell(0); break;
    case 32: t_cell(1); break;
    case 33: rtin = 1; break;
    case 34: rcur &= ~8; rfld = 2; rfd = rdepth; break;    /* \*\fldinst : a table formula -> its text */
    case 35: i = rfld; rfld = 0; if (i == 1) r_ign(); break;    /* \fldrslt : a formula's result is left out (worked out at opening) */
    case 36:                                                    /* \f : $10 in rcur = a Central European font (Word's \'f5 in it : o") */
        rfn = rnum;
        rcur &= ~0x10;
        for (i = 0; i < rce; ++i) if (RCE[i] == rnum) rcur |= 0x10;
        break;
    case 37: if (rnum == 238 && rce < 48) RCE[rce++] = rfn; break;      /* \fcharset238 in the font table */
#endif
    }
}

/* A szintabla egy bejegyzese (egy ';'-ig) : a legkozelebbi CTRL+1..8 szin (0 : automatikus) */
static void r_ctab(void)
{
    unsigned char k, j, best = 0;
    unsigned d, bd = 0xFFFF;
    int e;
    if (rseen) {
        for (k = 0; k < 8; ++k) {
            d = 0;
            for (j = 0; j < 3; ++j) { e = (rrgb[j] >> 1) - (rpal[k][j] >> 1); d += e * e; }
            if (d < bd) { bd = d; best = (unsigned char)(k + 1); }
        }
    }
    if (rcn < sizeof rctab) rctab[rcn++] = best;
    r_cnew();
}

static unsigned char r_hex(unsigned char c)
{
    return c <= '9' ? c - '0' : (unsigned char)((c | 32) - 'a' + 10);
}

#define R_ALPHA(c) (((c) | 32) >= 'a' && ((c) | 32) <= 'z')

/* Texte seul (UTF-8 ou ASCII) : fin de ligne CR, LF ou CR LF -> CR ; tabulation -> quatre espaces. */
static void t_byte(unsigned char c)
{
    if (rhex) {                                 /* octet de suite UTF-8 */
        if ((c & 0xC0) == 0x80) {
            rnum = (rnum << 6) | (c & 0x3F);
            if (--rhex) return;
            if (rnum != 0xFEFF) r_uni(rnum);    /* pas de BOM */
            return;
        }
        rhex = 0;                               /* sequence interrompue : c est traite normalement */
    }
    if (c == 10 && rneg) { rneg = 0; return; }  /* LF apres CR */
    rneg = 0;
    if (c == 13) { rneg = 1; r_put(CR); }
    else if (c == 10) r_put(CR);
    else if (c == 9) r_tab();
    else if (c < 32) return;
    else if (c < 128) r_put(c);
    else if (c >= 0xE0) { rnum = c & 0x0F; rhex = 2; }
    else if (c >= 0xC0) { rnum = c & 0x1F; rhex = 1; }
}

/* Un octet du fichier ; rst : 0 texte, 1 apres \, 2 mot, 3 nombre, 4-5 \'hh */
static void r_byte(unsigned char c)
{
    switch (rst) {
    case 0:
        if (c == '\\') rst = 1;
        else if (c == '{') { if (rdepth < sizeof rstack) { rstack2[rdepth] = rcol | (rhl << 4); rstack[rdepth++] = rcur; } rfirst = 1; }
        else if (c == '}') { if (rdepth) { rcur = rstack[--rdepth]; rcol = rstack2[rdepth] & 15; rhl = rstack2[rdepth] >> 4; if (rdepth < rctbl) rctbl = 0;
#ifdef CMDMODE
            if (rdepth < rpic) { r_picend(rimg); rpic = 0; }
            if (rdepth < rnop) rnop = 0;
            if (rfld > 1 && rdepth < rfd) rfld &= 1;
#endif
            } rfirst = 0; }
        else if (c == ';' && rctbl) r_ctab();
#ifdef CMDMODE
        else if (rpic && rdepth == rpic) r_pich(c);
#endif
        else if (c >= 32) { rfirst = 0; if (c < 128) r_put(c); else r_uni(cp1252_hi[c & 31]); }
        break;
    case 1:
        rst = 0;
        if (R_ALPHA(c)) { rlen = 1; rword[0] = c; rhas = rneg = 0; rnum = 0; rst = 2; return; }
        if (c == '\'') rst = 4;
        else if (c == '*') { if (rfirst) rcur |= 8; }
        else if (c == '~') r_put(' ');
        else if (c == '_') r_put('-');
        else if (c == '\n' || c == CR) r_put(CR);
        else if (c == '\\' || c == '{' || c == '}') r_put(c);
        rfirst = 0;
        break;
    case 2:
        if (R_ALPHA(c)) { if (rlen < 7) rword[rlen++] = c; break; }
        if (c == '-') { rneg = rhas = 1; rst = 3; break; }
        if (c >= '0' && c <= '9') { rhas = 1; rnum = c - '0'; rst = 3; break; }
        rst = 0; r_word(); if (c != ' ') r_byte(c);
        break;
    case 3:
        if (c >= '0' && c <= '9') { rnum = rnum * 10 + (c - '0'); break; }
        rst = 0; r_word(); if (c != ' ') r_byte(c);
        break;
    case 4:
        rhex = r_hex(c) << 4; rst = 5;
        break;
    default:
        rst = 0;
        rhex |= r_hex(c);
        rnum = rhex;                              /* pas de ?: (cc65 tronque a 8 bits) */
        if (rhex >= 0x80 && rhex < 0xA0) rnum = cp1252_hi[rhex & 31];
        if (rcp == 1250 || (rcur & 0x10)) {                        /* Windows-1250 : csak a magyar ő Ő ű Ű kulonbozik a 1252-tol */
            c = rhex & 0xDF;
            if (c == 0xD5) rnum = 0x150 | ((rhex >> 5) & 1);
            else if (c == 0xDB) rnum = 0x170 | ((rhex >> 5) & 1);
        }
        r_uni(rnum);
    }
}

/* Charge un fichier RTF comme nouveau document : le texte converti s'empile
   dans la banque 0, puis passe en bloc dans le suffixe (comme load_big). */
/* Az RTF / szoveg megnyitasa harom reszben (rtf_open) : a / c resz a 10. overlayben, a b a fo ciklus az 1.-ben. */
static unsigned char rl_ok, rl_first, rl_go;

static void load_rtf_b(void)
{
    unsigned k;
    int n;
    for (;;) {
        if (sd_on) {
            n = SD_SIZE - spos > 256 ? 256 : (int)(SD_SIZE - spos);
            if (n > 0) { reu_move(1, outbuf, rlim + spos, n); spos += n; }
        } else n = cbm_read(2, outbuf, 256);
        if (n <= 0) break;
        if (rl_first) {
            rl_first = 0;
            if (!rtxt && (n < 5 || memcmp(outbuf, "{\\rtf", 5))) { rl_ok = 0; break; }
        }
        if (rtxt) for (k = 0; k < (unsigned)n; ++k) t_byte(outbuf[k]);
        else for (k = 0; k < (unsigned)n; ++k) r_byte(outbuf[k]);
        pg_add((unsigned)n);
        if (rfull) break;
    }
    if (rl_ok) r_flush();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
/* Az Ultimate FTP-mountja a megnyitott fajlt a /Temp/cache/ftp/ alatt tartja (a nev az utvonalbol : a "/" jelek helyett "_"), es csak a fajl letezeset nezi :
   mentes utan vagy ha a szerveren valtozott, a regi tartalmat adja. Megnyitas elott toroljuk a bejegyzest, igy mindig a friss fajl jon. */
static const char tr1[] = S_TRUNC, tr2[] = S_TRUNC2;      /* az overlay rodata-jaban (nem a rezidens szovegek kozott) */
#pragma code-name (push, "OVERLAY14")
static void ftp_uncache_(void)
{
    char *k = (char *)outbuf, *p = SD_PATH, *o = k, *nm;
    if (strncmp(p, "/ftp/", 5)) return;
    p = strchr(p + 5, '/');                     /* a szerver neve utan : a mappa */
    if (p) for (; *p; ++p) *o++ = *p == '/' ? '_' : *p;
    *o++ = '_';
    nm = o;
    if ((unsigned)(o - k) + strlen(SD_NAME) > 127) return;      /* a cache-bejegyzes neve nem fer az SD_NAME-be */
    strcpy(o, SD_NAME);
    memcpy(sd_tmp, SD_PATH, 64);
    strcpy(SD_PATH, "/Temp/cache/ftp");
    sd_chdir();
    strcpy(SD_NAME, k);
    sd_delete();
    memcpy(SD_PATH, sd_tmp, 64);
    strcpy(SD_NAME, nm);                        /* az eredeti nev a kulcs vege */
    sd_bad = 0;
    disk_busy(1);
    for (o = (char *)0; (unsigned)o < 20; o = (char *)((unsigned)o + 1)) {      /* az elso megnyitas tolti le a fajlt az FTP-rol : amig az tart, hibat ad ; legfeljebb kb. 20 s-ig varunk (masodpercenkent probalunk) */
        if (!sd_open(1)) { sd_close(); break; }
        for (k = (char *)(unsigned)PEEK(0xA2); (unsigned char)((unsigned char)PEEK(0xA2) - (unsigned char)(unsigned)k) < 60; ) ;
    }
    disk_busy(0);
    sd_bad = 0;
}
#pragma code-name (pop)
#pragma code-name (push, "CODE")                  /* a stub rezidens (nem az OVL8-ban : az ovl_load(14) felulirna) */
static void ftp_uncache(void) { unsigned char o = ovl_cur; ovl_load(14); ftp_uncache_(); if (o) ovl_load(o); }
#pragma code-name (pop)
#ifdef CMDMODE
/* 26f-U : a text file named .md : Markdown (rtxt 2). Show markdown on (bit 6 at $2F0) : an RTF (3) or a .md (4) as its codes, as text */
static void md_name(void)
{
    char *e = strrchr(sd_on ? SD_NAME : filename, '.');
    unsigned char md = e && !((e[1] ^ 'M') & 0x5F) && !((e[2] ^ 'D') & 0x5F) && !e[3];
    mb_raw(1, outbuf, 0x0302E0UL, 1);
    if (!rtxt) { if (outbuf[0] & 0x40) rtxt = 3; }
    else if (rtxt == 1 && md) rtxt = outbuf[0] & 0x40 ? 4 : 2;
}
extern dpos md_len;                             /* (mdfix.s, in this overlay) */
extern unsigned char md_fm;
void md_fix(void);
#endif
static void load_rtf_a(void)
{
    unsigned char ok;
    rl_go = 0;
    rlim = suf_end;
#ifdef CMDMODE
    if (rl_mem) { rlim = rl_mem; spos = 0; blk_old = (unsigned)(SD_SIZE >> 8); }
    else {
    md_name();
#endif
    if (!sd_on) scan_dir(filename);             /* la taille du fichier (en blocs) pour la barre de progression */
    disk_busy(1);
    ok = fo_r(filename);
    if (ok && sd_on) { sd_bad = 0; ok = fo_r(filename); }       /* egyszer ujraprobaljuk (felbehagyott listazas, atmeneti UCI hiba) */
    if (ok != 0) { disk_busy(0); disk_status(); show_disk_error(); return; }
    if (sd_on) {                                /* SD : tout le fichier d'un coup dans le REU (DMA), traite ensuite */
        sdk(sd_size());
        if (SD_SIZE + 8192UL > suf_end) { fc(); disk_busy(0); message(S_OPENRTF, S_FULL, 0, 0); return; }
        rlim = suf_end - SD_SIZE;
        SD_REU = rlim + REU_RB;
        SD_RLEN = SD_SIZE;
        memset(outbuf, 0xA5, 8);                /* jelzo a fajl veg elott : ha a betoltes utan is ott van, a fajl csonkan erkezett (az Ultimate FTP-mountjanak elavult gyorsitotara) */
        reu_move(0, outbuf, suf_end - 8, 8);
        sdk(sd_loadreu());
        reu_move(1, outbuf, suf_end - 8, 8);
        fc();
        if (SD_SIZE > 8 && outbuf[0] == 0xA5 && outbuf[1] == 0xA5 && outbuf[2] == 0xA5 && outbuf[7] == 0xA5) { disk_busy(0); message(S_OPENRTF, tr1, tr2, 0); return; }
        spos = 0;
        blk_old = (unsigned)(SD_SIZE >> 8);
    }
#ifdef CMDMODE
    }
#endif
    win_base = suf_len = lines_before = 0; lines_exact = 1; ix_reset();
    win_style = sc_ok = win_al_ok = doclen = 0;
    first_mark = 0xFFFFFFFFUL;
    pg_begin(S_LOADING, (dpos)blk_old << 8);
    rcur = remit = rdepth = rfirst = rst = rskip = rfull = rhex = rneg = rcol = rhl = rctbl = rcn = rseen = ral = 0;
#ifdef CMDMODE
    rpic = rnop = rfld = rce = 0;
    rtn = rto = rtin = rtb = rtp = 0;
    img_clear();                                /* a new document : the image slots from the first */
#endif
    rnewp = 1;
    ruc = 1;
    rcp = 0;
    rl_ok = rl_first = rl_go = 1;
}

static void load_rtf_c(void)
{
    unsigned k;
    dpos off, total;
#ifdef CMDMODE
    if (rtxt == 2 && rl_ok) { md_len = win_base; md_fix(); win_base = md_len; if (md_fm) first_mark = 0; }
#endif
    if (!sd_on) cbm_close(2);
    disk_busy(0);
    pg_end();
    op_ok = rl_ok;
    if (rl_ok) {
        total = win_base;
        for (off = total; off; ) {              /* de la fin au debut : les zones peuvent se recouvrir */
            k = off > 256 ? 256 : (unsigned)off;
            off -= k;
            reu_move(1, outbuf, off, k);
            reu_move(0, outbuf, suf_end - total + off, k);
        }
        suf_len = total;
        win_base = doclen = 0;
        doc_fmt = rtxt == 1 ? 2 : rtxt == 3 || !rtxt ? 1 : 3;   /* (26f-U : 3 Markdown ; rtxt 3 the codes of an RTF, 4 of a .md) garde le nom : F1 enregistre dans le meme format au meme endroit */
    } else {
        message(S_OPENRTF, S_BADRTF, 0, 0);
        filename[0] = 0;
    }
    cursor = 0;
    anchor = NOSEL;
    top = 0;
    dirty = 0;                                  /* a megnyitott fajl modositatlan (nincs csillag, a billentyuzet nem vilagit) */
    layout_all();
    pull_tail();
    style = style_before(0);
    if (rfull) message(S_OPENRTF, S_FULL, 0, 0);
}

#pragma rodata-name (pop)
#pragma code-name (pop)
static dpos rtf_tot;                            /* essai a blanc : octets comptes */
static unsigned char rtf_dry;
static void rtf_put(unsigned n)                 /* (26f-U : resident, the table writer in OVERLAY16 uses it too) */
{
    if (rtf_dry) rtf_tot += n;
#ifdef CMDMODE
    else if (rtf_ra) { reu_move(0, outbuf, rtf_ra, n); rtf_ra += n; }      /* (the codes view : into the REU) */
#endif
    else { fw(outbuf, n); pg_add(n); }
}
#ifdef CMDMODE
static dpos tbl_rtf(dpos g);
static dpos rtf_tbl(dpos g)                     /* 26f-U : a table at g as an RTF table (OVERLAY16), the place after it */
{
    dpos e;
    ovl_load(16);
    e = tbl_rtf(g);
    ovl_load(6);
    return e;
}
#endif
/* L'ecriture RTF est dans l'overlay 6 (avec save_doc et load_named) : l'overlay 1 est plein. */
#pragma code-name (push, "OVERLAY6")
#pragma rodata-name (push, "OVERLAY6")
/* Unicode des codes internes 128 a 189 (copie de ucode, pour cet overlay). */
/* (ucode_w : the resident ucode now) */
/* Ecrit tout le document en RTF (octets non ASCII : \uN?). */
static unsigned char *w_str(unsigned char *o, const char *s)
{
    strcpy((char *)o, s);
    return o + strlen(s);
}

#ifdef REUTEST
static char rtfname[22];
#endif

#ifdef CMDMODE
static unsigned char rtf_al;                    /* 26f-U : the paragraph's alignment code (an image's side) */
#endif

#ifdef CMDMODE
static unsigned char *md_sw(unsigned char *o, unsigned char d)     /* Markdown : the stars that toggle the styles in d */
{
    if (d & BOLD) { *o++ = '*'; *o++ = '*'; }
    if (d & ITALIC) *o++ = '*';
    return o;
}
#endif
static void rtf_body(void)
{
    unsigned char *wbuf = outbuf + 400;          /* entree : 64 octets en fin de outbuf, sortie en debut */
    unsigned char *o, c, i, ws = 0, ns = 0, cf, hl, wcf = 0, whl = 0, pcr = 1;
    unsigned u;
    dpos g, tot;
    unsigned k;
    o = outbuf;
    if (!rtf_txt) {
        o = w_str(outbuf, "{\\rtf1\\ansi\\ansicpg1252\\deff0{\\fonttbl{\\f0 Times New Roman;}}{\\colortbl;");
        for (i = 0; i < 8; ++i) {
            o = w_str(o, "\\red");
            o = (unsigned char *)utoa_simple((char *)o, rpal[i][0]);
            o = w_str(o, "\\green");
            o = (unsigned char *)utoa_simple((char *)o, rpal[i][1]);
            o = w_str(o, "\\blue");
            o = (unsigned char *)utoa_simple((char *)o, rpal[i][2]);
            *o++ = ';';
        }
        o = w_str(o, "}\\f0\\fs24 ");
    }
    tot = doc_total();
    for (g = 0; g < tot; g += k) {
        k = tot - g > 64 ? 64 : (unsigned)(tot - g);
        doc_read(wbuf, g, k);
        for (i = 0; i < k; ++i) {
            c = wbuf[i];
            if (o > outbuf + 300) { rtf_put((unsigned)(o - outbuf)); o = outbuf; }
#ifdef CMDMODE
            if (c == 0xBE && pcr && !rtf_txt) {         /* 26f-U : a table (its border line at a paragraph start) */
                rtf_put((unsigned)(o - outbuf));
                o = outbuf;
                g = rtf_tbl(g + i);
                k = 0;
                break;
            }
            pcr = c == CR;
            if (ns >= 0xFD) {                           /* 26f-U : the image (IMG_C n k w) : its shape (the image tool wrote it) */
                if (ns == 0xFD && !rtf_txt && c >= 0x20 && c < 0x7F) {
                    rtf_put((unsigned)(o - outbuf));
                    o = outbuf;
                    r_imgbeg(c | (rtf_al == AL_C ? 0x300 : rtf_al == AL_R ? 0x600 : 0));
                    while ((cf = r_imgget()) != 0) rtf_put(cf);         /* (cf : free here) */
                }
                ++ns;
                continue;
            }
            if (c == IMG_C) { ns = 0xFD; continue; }
#endif
            if (IS_MARK(c)) {
#ifdef CMDMODE
                if (rtf_txt == 2) { ns = STATE(c) & (BOLD | ITALIC); continue; }     /* Markdown : written at the next character */
#endif
                if (rtf_txt) continue;
                ns = STATE(c);
                if (ns == ws) continue;
                if ((ns ^ ws) & BOLD) o = w_str(o, ns & BOLD ? "\\b" : "\\b0");
                if ((ns ^ ws) & ITALIC) o = w_str(o, ns & ITALIC ? "\\i" : "\\i0");
                if ((ns ^ ws) & UNDERLINE) o = w_str(o, ns & UNDERLINE ? "\\ul" : "\\ulnone");
                cf = (ns & 0x80) ? 2 : (ns & 0x40) ? (unsigned char)(((ns >> 3) & 7) + 1) : 0;                 /* RVS : feher betu, a szin a kiemeles */
                hl = (ns & 0x80) ? ((ns & 0x40) ? (unsigned char)(((ns >> 3) & 7) + 1) : 1) : 0;
                if (cf != wcf) { o = w_str(o, "\\cf"); o = (unsigned char *)utoa_simple((char *)o, cf); wcf = cf; }
                if (hl != whl) { o = w_str(o, "\\highlight"); o = (unsigned char *)utoa_simple((char *)o, hl); whl = hl; }
                *o++ = ' ';
                ws = ns;
            } else if (c == AL_J || c == AL_C || c == AL_R) {      /* bekezdes-igazitas */
#ifdef CMDMODE
                rtf_al = c;
#endif
                if (!rtf_txt) { o = w_str(o, "\\q"); *o++ = "rj?c"[c & 3]; *o++ = ' '; }
            } else if (c == CR) {
#ifdef CMDMODE
                rtf_al = 0;
#endif
#ifdef CMDMODE
                if (rtf_txt == 2) { o = md_sw(o, ws); ws = 0; }            /* Markdown : the styles end with the line */
#endif
                o = w_str(o, rtf_txt ? "\n" : "\\par\\pard\n");
            } else if (c >= 128) {
#ifdef CMDMODE
                if (rtf_txt == 2 && ns != ws) { o = md_sw(o, ws ^ ns); ws = ns; }
#endif
                u = c - 128u < sizeof ucode / 2 ? ucode[c - 128] : '?';
                if (!rtf_txt) {
                    o = w_str(o, "\\u");
                    o = (unsigned char *)utoa_simple((char *)o, u);
                    *o++ = '?';
                } else if (u < 0x80) *o++ = (unsigned char)u;
                else if (u < 0x800) { *o++ = (unsigned char)(0xC0 | (u >> 6)); *o++ = (unsigned char)(0x80 | (u & 0x3F)); }
                else { *o++ = (unsigned char)(0xE0 | (u >> 12)); *o++ = (unsigned char)(0x80 | ((u >> 6) & 0x3F)); *o++ = (unsigned char)(0x80 | (u & 0x3F)); }
            } else if (c >= 32) {
#ifdef CMDMODE
                if (rtf_txt == 2) {
                    if (ns != ws) { o = md_sw(o, ws ^ ns); ws = ns; }
                    if (c == '*' || c == '\\') *o++ = '\\';
                }
#endif
                if (!rtf_txt && (c == '\\' || c == '{' || c == '}')) *o++ = '\\';
                *o++ = c;
            }
        }
    }
    if (!rtf_txt) *o++ = '}';
    rtf_put((unsigned)(o - outbuf));
}

/* name : tampon stable (rtfname) ; un premier passage a blanc donne la taille. */
#ifdef CMDMODE
static unsigned char write_rtf2(char *name);
static unsigned char write_rtf(char *name)      /* 26f-U : a Markdown document : as text, its styles as Markdown (Show markdown on : as they are) */
{
    unsigned char r;
    if (doc_fmt & 1) { mb_raw(1, outbuf, 0x0302E0UL, 1); rtf_txt = outbuf[0] & 0x40 ? 1 : doc_fmt - 1; }
    r = write_rtf2(name);
    if (doc_fmt & 1) rtf_txt = 0;
    return r;
}
static unsigned char write_rtf2(char *name)
#else
static unsigned char write_rtf(char *name)
#endif
{
    rtf_dry = 1;
    rtf_tot = 0;
    rtf_body();
    rtf_dry = 0;
    if (!fit_check(rtf_tot, name)) return 0;
    pg_begin(S_SAVING, rtf_tot);
    sd_bad = 0;                                 /* egy korabbi, mar elintezett SD-hiba (pl. meret / listazas) ne szamitson a mentes sikerebe */
    disk_busy(1);
    if (fo_w() == 0) {
        rtf_body();
        fc();
    }
    disk_busy(0);
    pg_end();
    if (disk_status() >= 20) { show_disk_error(); return 0; }
    dirty = 0;
    draw_status();
    op_ok = 1;
    return 1;
}
#ifdef CMDMODE
static void codes_body(unsigned char dry)       /* 26f-U, the codes view : the document as rtf_txt says, into the REU at rtf_ra (dry : its size) */
{
    if (dry) {
        mb_raw(1, outbuf, 0x0302E0UL, 1);
        rtxt = outbuf[0] & 0x40 ? doc_fmt + 2 : doc_fmt - 1;     /* read back : on, as text (3 / 4) ; off, RTF (0) / Markdown (2) */
        rtf_txt = outbuf[0] & 0x40 ? doc_fmt - 1 : 1;            /* written : on, the codes ; off, the text */
    }
    rtf_dry = dry;
    rtf_tot = 0;
    rtf_body();
    rtf_dry = 0;
}
#endif

#pragma rodata-name (pop)
#pragma code-name (pop)

static void rtf_open(void)
{
    ovl_load(8);
    load_rtf_a();
    if (!rl_go) return;
    ovl_load(1);
    load_rtf_b();
    ovl_load(8);
    load_rtf_c();
}
static void txt_open(void) { rtxt = 1; rtf_open(); rtxt = 0; }
#ifdef CMDMODE
static void codes_view(void)                    /* 26f-U : Show markdown switched : the codes of an RTF / Markdown document, or its text back */
{
    unsigned char s = sd_on, d = dirty;
    if (!(doc_fmt & 1)) return;
    ovl_load(6);
    codes_body(1);
    ovl_load(9);
    if (!codes_room()) return;
    ovl_load(6);
    codes_body(0);
    rtf_ra = rtf_txt = 0;
    sd_on = 1;                                  /* (load_rtf_b reads the REU as with an SD file) */
    rtf_open();
    sd_on = s;
    rl_mem = 0;
    rtxt = 0;
    dirty = d;
}
#endif
static unsigned char rtf_write(char *name)
{
    unsigned char r;
    op_ok = 0;
    ovl_load(6);
    r = write_rtf(name);
    if (op_ok) bck_saved();
    return r;
}
static unsigned char txt_write(char *name)
{
    unsigned char r;
    rtf_txt = 1;
    r = rtf_write(name);
    rtf_txt = 0;
    return r;
}
#endif

#ifdef REU
/* ------------------------------------------------------------------ */
/* Sauvegarde rapide : le fichier NOM.bck contient le journal des modifications depuis le dernier
   enregistrement complet. Au chargement, il est rejoue sur le fichier de base. Overlay 3. */
#pragma code-name (push, "OVERLAY3")
#pragma rodata-name (push, "OVERLAY3")

static char bckname[20];
static dpos base_len;                           /* le document tel qu'il est au fichier de base */
static unsigned base_sig;

/* SD : le nom du fichier devient celui du .bck (on = 1), puis redevient le nom du document (on = 0). */
static void sd_bck(unsigned char on)
{
    char *e;
    if (on) {
        e = strrchr(SD_NAME, '.');
        if (!e) e = SD_NAME + strlen(SD_NAME);
        SD_PE = (unsigned char)(e - SD_NAME);
        strncpy(SD_SV, e, 7);
        SD_SV[7] = 0;
        strcpy(e, ".bck");
    } else strcpy(SD_NAME + SD_PE, SD_SV);
}

static void make_bck(void)
{
    unsigned char i = 0;
    while (filename[i] && filename[i] != '.' && i < 12) { bckname[i] = filename[i]; ++i; }
    bckname[i] = 0;
    strcat(bckname, ".\x42\x43\x4B");                /* ".bck" en PETSCII */
}

/* Signature : trois echantillons de 128 octets (debut, milieu, fin) et la longueur.
   Attention : pas de ?: imbriques sur des dpos (cc65 tronque a 16 bits avec extension de signe :
   l'echantillon de fin lisait une adresse REU hors du document, donc differente a chaque session). */
static unsigned doc_sig(void)
{
    dpos t = doc_total(), g;
    unsigned sig = (unsigned)t;
    unsigned char i, k, j;
    for (j = 0; j < 3; ++j) {
        g = 0;
        if (j == 1) g = t / 2;
        else if (j == 2 && t > 128) g = t - 128;
        k = 128;
        if (t - g < 128) k = (unsigned char)(t - g);
        doc_read(outbuf, g, k);
        for (i = 0; i < k; ++i) sig = ((sig << 1) | (sig >> 15)) ^ outbuf[i];
    }
    return sig;
}

/* Le document est identique a son fichier : le journal repart de zero. */
static void base_set(unsigned char keep)
{
    base_len = doc_total();
    base_sig = doc_sig();
    if (!keep) jr_clear();                      /* enregistrement : le journal reste (annuler), seul son debut avance */
    jb = jr_len;
    jr_ld = 0xFFFF;                             /* pas de prolongation d'un enregistrement d'avant la base */
    jr_ok = filename[0] != 0;
}

/* Efface le .bck (cmdname recoit la commande de suppression). */
static void bck_del(void)
{
    if (sd_on) { sd_bck(1); sd_delete(); sd_bck(0); sd_bad = 0; return; }
    make_bck();
    strcpy(cmdname, "S0:");
    strcat(cmdname, bckname);
    cbm_open(15, dev, 15, cmdname);
    cbm_close(15);
}

/* Apres un enregistrement complet : nouvelle base, et le .bck n'a plus lieu d'etre. */
static void bck_saved_(void)
{
    base_set(1);
    if (jr_ok) bck_del();
}

static void bck_keep_(void);                    /* (fix68, OVERLAY20) */
static void bck_keep(void) { unsigned char o = ovl_cur; ovl_load(20); bck_keep_(); ovl_load(o); }

static void quick_save_(void)
{
    unsigned char *hd = (unsigned char *)inputbuf;      /* a fejlec 13 bajtja a (most szabad) beviteli pufferben */
    unsigned char again = 1;
    if (jr_len == jb) { bck_del(); dirty = 0; shown_dirty = 255; draw_status(); return; }
    make_bck();
    if (!fit_check(13UL + jr_len - jb, bckname)) return;
    bck_keep();
    memcpy(hd, "PBK3", 4);
    hd[4] = (unsigned char)base_len; hd[5] = (unsigned char)(base_len >> 8);
    hd[6] = (unsigned char)(base_len >> 16); hd[7] = (unsigned char)(base_len >> 24);
    hd[8] = (unsigned char)base_sig; hd[9] = (unsigned char)(base_sig >> 8);
    hd[10] = (unsigned char)(jr_len - jb); hd[11] = (unsigned char)((jr_len - jb) >> 8); hd[12] = (unsigned char)((jr_len - jb) >> 16);
    for (;;) {
        sd_bad = 0;                             /* egy korabbi, mar elintezett SD-hiba ne szamitson bele */
        if (sd_on) sd_bck(1);
        pg_begin(S_SAVING, jr_len - jb);
        disk_busy(1);
        if (fo_w() == 0) {
            fw(hd, 13);
            write_reu(JR_BASE + jb, jr_len - jb);
            fc();
        }
        if (sd_on) sd_bck(0);
        disk_busy(0);
        pg_end();
        if (disk_status() < 20) break;
        if (!sd_on || !again) { show_disk_error(); return; }
        again = 0;                              /* az SD (UCI) atmeneti hibaja : egyszer ujraprobaljuk */
    }
    dirty = 0;
    shown_dirty = 255;
    draw_status();
}

#pragma code-name (push, "OVERLAY20")
#pragma rodata-name (push, "OVERLAY20")
/* (fix68) A regi .bck megorzese a gyorsmentes elott : NEV_.bck (a valasztoban rejtett, mint a .bck) : egy hibas gyorsmentes
   (vagy egy elcsuszott .bck) utan az elozo valtozat megmarad. SD / USB : a REU-n at masolva (a dokumentum ket resze kozti
   szabad helyen ; ha nem fer : nincs masolat) ; lemez : atnevezes. */
static const char bk_sd[] = "_.bck", bk_d[] = "\x5F.\x42\x43\x4B", bk_s0[] = "S0:";
static void bck_keep_(void)
{
    dpos n = 0, a = win_base + 0x1000UL;
    if (sd_on) {
        char *e;
        strcpy((char *)outbuf, SD_NAME);        /* (sd_bck az OVERLAY3-ban) */
        e = strrchr(SD_NAME, '.');
        if (!e) e = SD_NAME + strlen(SD_NAME);
        strcpy(e, bk_sd + 1);
        if (sd_open(1) == 0) {
            sd_size();
            n = SD_SIZE;
            if (n && a + n + 0x1000UL <= suf_end - suf_len) { SD_REU = a + REU_RB; SD_RLEN = n; sd_loadreu(); }
            else n = 0;
            sd_close();
        }
        if (n) {
            strcpy(e, bk_sd);
            if (sd_open(0x0A) == 0) { SD_REU = a + REU_RB; SD_RLEN = n; sd_savereu(); sd_close(); }
        }
        strcpy(SD_NAME, (char *)outbuf);
        sd_bad = 0;
        return;
    }
    strcpy(cmdname, bk_s0);                     /* lemez : S0:nev_.bck, R0:nev_.bck=nev.bck */
    strcat(cmdname, bckname);
    strcpy(cmdname + strlen(cmdname) - 4, bk_d);
    if (strlen(cmdname) > 19) strcpy(cmdname + 14, bk_d);        /* (16 karakter) */
    cbm_open(15, dev, 15, cmdname);
    cbm_close(15);
    cmdname[0] = 'R';
    cmdname[strlen(cmdname) + 1] = 0; cmdname[strlen(cmdname)] = '=';
    strcat(cmdname, bckname);
    cbm_open(15, dev, 15, cmdname);
    cbm_close(15);
    disk_status();
}
#pragma rodata-name (pop)
#pragma code-name (pop)

/* Rejoue les enregistrements du .bck (canal 2 ouvert, apres l'en-tete). */
static void bck_replay(dpos total)
{
    static unsigned char h[7];
    static dpos gp;
    static unsigned del, ins, k;
    static dpos done;
    done = 0;
    while (done + 7u <= total && fr(h, 7) == 7) {
        gp = h[0] | ((dpos)h[1] << 8) | ((dpos)h[2] << 16);
        del = h[3] | ((h[4] & 0x3F) << 8);
        ins = h[5] | (h[6] << 8);
        jr_blk = (h[4] & 0x80) ? ((h[4] & 0x40) ? 1 : 2) : 0;       /* les operations en bloc restent des blocs */
        done += 7 + ins;
        if (done > total) break;
        if (gp > win_base + doclen + suf_len) break;
        while (del) {                           /* (darabokban : egy blokk-torles (kivagas) nagyobb lehet a 2 KB-os ablaknal - "Document full" volt) */
            k = del > 256 ? 256 : del;
            if (gp < win_base || gp + k > win_base + doclen) relocate(para_start(gp > 400 ? gp - 400 : 0));
            if (gp < win_base) return;
            if (gp + k > win_base + doclen) k = (unsigned)(win_base + doclen - gp);
            if (!k || !replace((unsigned)(gp - win_base), (unsigned)(gp - win_base) + k, 0, 0, 0)) return;
            del -= k;
        }
        while (ins) {
            k = ins > 400 ? 400 : ins;
            if (MAXDOC - doclen < ROOM + 400 || gp < win_base || gp > win_base + doclen)
                relocate(para_start(gp > 400 ? gp - 400 : 0));      /* avant de lire : para_start se sert d'outbuf */
            if (fr(outbuf, k) != (int)k) return;
            if (!replace((unsigned)(gp - win_base), (unsigned)(gp - win_base), outbuf, k, 0)) return;
            gp += k;
            ins -= k;
        }
    }
}

/* Apres le chargement d'un fichier : s'il y a un .bck qui lui correspond, on le rejoue. */
static void bck_loaded_(void)
{
    static unsigned char hd[13];
    static dpos total;
    unsigned char good = 0, ok;
    base_set(0);
    if (!jr_ok) return;
    if (bck_skip) return;                       /* RESTORE+RUN/STOP : le fichier seul */
    make_bck();
    if (sd_on) sd_bck(1);
    disk_busy(1);
    if (fo_r(bckname) == 0) {
        if (fr(hd, 13) == 13 && !memcmp(hd, "PBK", 3) && (hd[3] == '2' || hd[3] == '3')) {
            total = hd[10] | ((dpos)hd[11] << 8) | ((dpos)hd[12] << 16);
            /* PBK2 : sa signature etait faussee (voir doc_sig), seule la longueur compte */
            ok = base_len == (hd[4] | ((dpos)hd[5] << 8) | ((dpos)hd[6] << 16) | ((dpos)hd[7] << 24))
                 && (hd[3] == '2' || base_sig == (hd[8] | (hd[9] << 8)));
            if (!ok) {                          /* jamais de perte silencieuse : on propose de l'appliquer */
                disk_busy(0);
                ok = message(S_OPEN, S_BCKBAD, S_BCKASK, 1);
                disk_busy(1);
            }
            if (ok) {
                quiet = 1;
                bck_replay(total);
                jr_blk = 0;
                quiet = 0;
                good = 1;
#ifdef CMDMODE
                jr_ok = 0;                      /* (fix67) a Upic ures naplot kezd : a kovetkezo gyorsmentes a .bck valtozasait elhagyna (a regi .bck elveszne, a helyek elcsusznak) : teljes mentes lesz belole */
#endif
            }
        }
        fc();
    }
    if (sd_on) sd_bck(0);
    disk_busy(0);
    disk_status();                              /* efface une erreur "fichier absent" */
    if (good) {
        goto_global(0, 0);
        cursor = top = 0;
        anchor = NOSEL;
        layout_all();
        style = style_before(0);
        dirty = 0;
        message(S_OPEN, S_RESTORED, 0, 0);
    }
}
#pragma rodata-name (pop)
#pragma code-name (pop)

/* ------------------------------------------------------------------ */
/* Annuler / refaire (overlay 4). Annuler defait le dernier enregistrement du journal : les octets
   inseres sont supprimes, les octets supprimes (banque R) reviennent ; une frappe = une lettre par pas.
   Le journal et la banque R gardent ce qui a ete defait : refaire le rejoue (pile de 255 pas au plus
   a la fin de la banque R, vidée par toute nouvelle modification). */
#pragma code-name (push, "OVERLAY4")
#pragma rodata-name (push, "OVERLAY4")
static unsigned char uh[7];
static dpos ug;
static unsigned udel, uins;
static unsigned ua;                             /* position (fenetre) apres la modification */
static dpos ugp;                                /* idem, globale */

static unsigned char uf;                        /* drapeaux de l'enregistrement lu */

static void u_hdr(dpos at)
{
    reu_move(1, uh, JR_BASE + at, 7);
    ug = uh[0] | ((dpos)uh[1] << 8) | ((dpos)uh[2] << 16);
    udel = uh[3] | ((uh[4] & 0x3F) << 8);
    uf = uh[4] & 0xC0;
    uins = uh[5] | (uh[6] << 8);
}

/* Le dernier enregistrement disparait : le precedent devient le dernier (son debut est dans la pile L). */
static void u_pop(void)
{
    rl -= udel;
    jr_len = jr_last;
    if (jr_n) --jr_n;
    if (jr_n) {
        jr_last = 0;
        reu_move(1, &jr_last, l_base + 3UL * (jr_n - 1), 3);
        u_hdr(jr_last);
        jr_lp = ug;
        jr_ld = jr_len <= jb ? 0xFFFF : udel;
        jr_li = uins;
        jr_lf = uf;
    }
    if (jr_len < jb) jr_ok = 0;
}

/* La fenetre doit contenir [g, g + n). */
static unsigned char u_win(dpos g, unsigned n)
{
    if (g < win_base || g + n > win_base + doclen) relocate(para_start(g > 400 ? g - 400 : 0));
    ugp = g;
    ua = (unsigned)(g - win_base);
    return g >= win_base && g + n <= win_base + doclen;     /* un paragraphe trop long peut laisser g hors de la fenetre */
}

/* Supprime n octets a partir de la position globale g, fenetre apres fenetre (n peut depasser la fenetre). */
static void u_del(dpos g, unsigned n)
{
    unsigned d;
    while (n) {
        if (g < win_base || g >= win_base + doclen) relocate(para_start(g > 400 ? g - 400 : 0));
        ua = (unsigned)(g - win_base);
        if (g < win_base || ua >= doclen) break;
        d = doclen - ua;
        if (d > n) d = n;
        if (!replace(ua, ua + d, 0, 0, 0)) break;
        n -= d;
    }
    u_win(g, 0);
}

/* Insere n octets du REU (adresse ra) a la position globale ugp, par morceaux. */
static void u_put(dpos ra, unsigned n)
{
    unsigned k, m;
    for (k = 0; k < n; k += m) {
        m = n - k > 400 ? 400 : n - k;
        if (MAXDOC - doclen < ROOM + 400) {     /* fenetre pleine : elle repart juste avant ugp */
            relocate(para_start(ugp > 400 ? ugp - 400 : 0));
            ua = (unsigned)(ugp - win_base);
        } else if (ugp < win_base || ugp > win_base + doclen) u_win(ugp, 0);
        reu_move(1, outbuf, ra + k, m);         /* apres le deplacement de la fenetre : para_start se sert d'outbuf */
        if (!replace(ua, ua, outbuf, m, 0)) break;
        ua += m;
        ugp += m;
    }
}

static void u_end(void)
{
    unsigned k;
    quiet = jr_off = 0;
    cursor = ua;
    anchor = NOSEL;
    dirty = 1;
    layout_all();
    k = line_of(cursor);
    if (k < top || k >= top + VISIBLE) top = k > 4 ? k - 4 : 0;
    style = style_before(cursor);
    draw_text_area();
}

static void u_none(void)
{
#ifdef LANG_EN
    message(S_UNDO, "Nothing to undo.", 0, 0);
#else
    message(S_UNDO, "Rien " C_AGRAVE " annuler.", 0, 0);
#endif
}

static void u_far(void)
{
    quiet = jr_off = 0;
    layout_all();
    draw_text_area();
#ifdef LANG_EN
    message(S_UNDO, "Too far from the window.", 0, 0);
#else
    message(S_UNDO, "Hors de la fen" C_ECIRC "tre.", 0, 0);
#endif
}

/* Annule un enregistrement entier (journal, banque R). Renvoie 0 si la fenetre ne peut pas l'atteindre. */
static unsigned char u_full(void)
{
    if (!u_win(ug, 0)) return 0;
    u_del(ug, uins);
    u_put(R_BASE + rl - udel, udel);
    u_pop();
    return 1;
}

static void undo_(void)
{
    static unsigned char part, e, cont;
    static unsigned k;
    for (;;) {
        if (!jr_n) { u_none(); return; }
        u_hdr(jr_last);
        if (udel || uins) break;
        u_pop();                                /* enregistrement vide (frappe effacee) : on passe */
    }
    quiet = jr_off = 1;
    part = e = 0;
    if (!udel && uins > 1 && !(uf & 0x80)) {    /* frappe : une lettre par pas (avec son marqueur de style) */
        if (!u_win(ug + uins - 2, 2)) { u_far(); return; }   /* les deux derniers octets de la frappe */
        k = IS_MARK(text[ua]) ? 2 : 1;
        if (k < uins) part = (unsigned char)k;
    }
    if (part) {
        if (replace(ua + 2 - part, ua + 2, 0, 0, 0)) {
            jr_lp = ug; jr_ld = 0; jr_li = uins - part;
            jr_len -= part;
            jr_hdr();
            if (jr_len < jb) jr_ok = 0;
        }
        ua += 2 - part;
        e = 0x80 | part;
    } else {
        do {                                    /* un bloc (coller, grande suppression) = plusieurs enregistrements */
            cont = uf & 0x40;
            if (!u_full()) { u_far(); return; }
            ++e;
        } while (cont && jr_n);
    }
    if (redo_n >= d_max) redo_n = 0;
    reu_move(0, &e, d_base + redo_n, 1);
    ++redo_n;
    u_end();
}

static void redo_(void)
{
    static unsigned char e;
    static unsigned k;
    static dpos g0;
    if (!redo_n) {
#ifdef LANG_EN
        message(S_REDO, "Nothing to redo.", 0, 0);
#else
        message(S_REDO, "Rien " C_AGRAVE " refaire.", 0, 0);
#endif
        return;
    }
    reu_move(1, &e, d_base + redo_n - 1, 1);
    quiet = jr_off = 1;
    if (e & 0x80) {                             /* une lettre de plus dans l'enregistrement de frappe */
        e &= 0x7F;
        u_hdr(jr_last);
        if (!u_win(ug + uins, 0)) { u_far(); return; }
        u_put(JR_BASE + jr_len, e);
        jr_lp = ug; jr_ld = 0; jr_li = uins + e;
        jr_len += e;
        jr_hdr();
    } else {                                    /* les enregistrements defaits reviennent, dans l'ordre */
        while (e--) {
            u_hdr(jr_len);
            g0 = ug;
            k = uins;
            if (!u_win(g0, 0)) { u_far(); return; }
            u_del(g0, udel);
            u_put(JR_BASE + jr_len + 7, k);
            jr_last = jr_len;
            ++jr_n;                             /* son debut est encore dans la pile L */
            jr_lp = g0; jr_ld = udel; jr_li = k; jr_lf = uf;
            jr_len += 7 + k;
            rl += udel;
        }
    }
    --redo_n;
    u_end();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void undo(void) { ovl_load(4); undo_(); }
static void redo(void) { ovl_load(4); redo_(); }

static void quick_save(void) { ovl_load(3); quick_save_(); }
static void bck_saved(void) { ovl_load(3); bck_saved_(); }
static void bck_loaded(void) { ovl_load(3); bck_loaded_(); }

#ifdef RTF
/* Texte seul : apres l'ecriture, la mise en forme disparait aussi de l'ecran et de la memoire : on recharge le fichier ecrit. */
static void txt_strip(void)
{
    op_ok = 0;
    load_any();
    if (op_ok) bck_loaded();
    redraw_all();
    op_ok = 1;
}

/* Enregistrer sous : le selecteur donne le nom, l'endroit (disque / SD) et le format (PLM, RTF, TXT). */
static void save_as(void)
{
    unsigned char r, was = sd_on, wf = doc_fmt, f, lose = has_fmt();   /* lose : van formazas */
    r = choose(S_SAVEAS, 1);
    redraw_all();
    if (!r) return;
    f = fmt_sel;
    if (f && !reu_on) { message(S_SAVEAS, S_NEEDREU, 0, 0); return; }
    sd_on = sd_sel;
    op_ok = 0;
    doc_fmt = f;                                /* (26f-U : 3 Markdown : write_rtf reads it) */
    if (f & 1) rtf_write(filename);
    else if (f == 2) txt_write(filename);
    else { save_doc(); op_ok = !dirty; }
    if (op_ok) {
        if (f == 2 && lose) txt_strip();        /* a formazas a kepernyorol es a memoriabol is eltunik */
        shown_dirty = 255;                      /* a cim (az uj nev) azonnal frissul */
        draw_status();
        rc(1);                                  /* legutobbi fajlok */
    } else { sd_on = was; doc_fmt = wf; }
}
#endif
/* RESTORE : annuler ; avec Shift : refaire ; avec RUN/STOP : le fichier revient du disque, sans le .bck
   (le .bck reste sur le disque) ; Shift + RUN/STOP : le fichier et son .bck rejoue. */
static void reload_doc(unsigned char with_bck)
{
    if (!filename[0] || !jr_ok) return;
    if (dirty && !message(with_bck ? S_RELOADB : S_RELOAD, S_RELOAD1, S_LOSE, 1)) return;
    op_ok = 0;
    load_any();
    if (op_ok) { bck_skip = !with_bck; bck_loaded(); bck_skip = 0; }
    redraw_all();
}

static void restore_key(void)
{
    handle_key((PEEK(0x028D) & 1) ? 0x19 : 0x1A);       /* RESTORE : annuler ; Shift + RESTORE : refaire */
}

/* F1 : sauvegarde rapide, ou enregistrement complet quand il n'y a pas encore de fichier de base. */
static void f1_save(void)
{
    if (filename[0] && jr_ok) quick_save(); else save_doc();
}
#endif

/* ------------------------------------------------------------------ */
/* Menus                                                               */

/* Couleurs suivantes : ecran et, sur REU, les leds du C64U. */
static void cycle_theme(void)
{
    next_theme();
    redraw_all();
#ifdef REU
    led_theme(theme_no);
#endif
}

#ifdef REU
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
#endif
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY9")
#pragma rodata-name (push, "OVERLAY9")
/* ---- A fajlvalaszto jovahagyasi es meret-lepesei (9. overlay) ---- */
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY12")
#pragma rodata-name (push, "OVERLAY12")
/* A bemountolt FTP-szerverek (/ftp/...) mappaiban minden fajlmuvelet halozati korut (0,4-0,8 s) : ott a lista fajlonkenti meretet es .bck-jat nem kerdezzuk le. */
static unsigned char lp_ftp(void)
{
    unsigned char r;
    io_hide();
    r = (LPATH[1] | 0x20) == 'f' && (LPATH[2] | 0x20) == 't' && (LPATH[3] | 0x20) == 'p' && (LPATH[4] == '/' || !LPATH[4]);
    io_show();
    return r;
}
/* Meretkod az SD_SIZE-bol (16 bites szamitassal, a bajtokbol): a felso 2 bit az egyseg (0 K, 1 M, 2 G), az also 14 bit az ertek (<= 999; 999K felett a kovetkezo egyseg). */
static unsigned size_code(void)
{
    unsigned char *q = (unsigned char *)&SD_SIZE;
    unsigned k = ((unsigned)q[2] << 6) | (q[1] >> 2), m;
    if (q[0] || (q[1] & 3)) ++k;                                    /* felfele kerekites K-ra (16 MB alatt) */
    if (!q[3] && q[2] < 16) {
        if (k < 1000) return k;
        return 0x4000 | ((k + 512) >> 10);
    }
    m = ((unsigned)q[3] << 4) | (q[2] >> 4);      /* MB, 16 MB felett */
    if (m < 1000) return 0x4000 | m;
    return 0x8000 | ((m + 512) >> 10);
}

#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
/* A fajlvalaszto kerete, cime es gombjai (csak elso rajzolaskor) : a 8. overlayben, hogy a 7. overlayben legyen hely. */
static const char fext8[NFMT][4] = FEXT_INIT;
static void pick_frame_(const char *title, unsigned char newbtn)
{
    if (pk_first == 1) {                /* 2 : csak a gombsor (hely- vagy formatumvaltas) */
        panel(3, 20, RQ_X, RQ_W);
        put_text(RQ_X + 16, 4, title, BOLD);
        button(RQ_X + RQ_W - 24 - BTN_W, 20, S_CANCEL);
        button(RQ_X + 24, 20, newbtn ? S_SAVEB : pk_btn ? S_OPENB : S_OK);      /* a kijelolt sor megnyitasa / a nevmezo szerinti mentes */
    }
    if (pk_btn && sd_ok) {              /* hely: Disk / C64U (kulon gombok, a kivalasztott lenyomott) */
        button_w(24, 7, 48, dlabel, !sd_pk);
        button_w(80, 7, 48, "C64U", sd_pk);
    }
    if (pk_btn && pk_save) {            /* formatum: PLM RTF TXT */
        unsigned char k;
        for (k = 0; k < NFMT; ++k) { strcpy(FMT_LB, fext8[k]); button_w(136 + FMT_DX * k, 7, FMT_W, FMT_LB, pk_fm == k); }
    }
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY12")
#pragma rodata-name (push, "OVERLAY12")

static void size_one(unsigned char r)           /* egy SD-fajl merete es az, hogy befer-e (SD_NAME / SD_PATH az hivo dolga) */
{
    io_hide();
    strcpy(SD_NAME, rawn[r]);
    io_show();
    if (!sd_open(1)) {
        sd_size();
        fsize[r] = size_code();
        sd_close();
        {                                       /* befer-e a REU-ba (suf_end a REU merete a tartalek nelkul) ; RAM-ban (REU nelkul) : MAXDOC */
            unsigned long n = SD_SIZE, lim = reu_on ? suf_end : (unsigned long)MAXDOC;
            char *e = strrchr(SD_NAME, '.');
            fgr[r] = e && !stricmp(e, ".plm") ? n > lim : e && !stricmp(e, ".rtf") ? n + 8192UL > lim : 2 * n + 8192UL > lim;
        }
    }
}
static void rq_sizes_(void)                    /* a LATHATO SD-fajlok merete (az UCI a lista olvasasa utan szabad) */
{
    unsigned char r, pc;
    info_i = nfiles;
    info_clk = 0;
    if (!sd_pk) return;
    memset(fgr, 0, MAXFILES);
    if (lp_ftp()) {                             /* FTP : fajlonkent halozati kerdes (0,5-1 s) : a valaszto hatterben tolti, soronkent (info_step) */
        for (r = 0; r < nfiles; ++r) if (!fsize[r]) fsize[r] = 0xFFFC;
        info_i = 0;
        return;
    }
    SD_NAME[127] = 0; strcpy(sd_tmp, SD_NAME);                    /* a dokumentum sajat neve */
    pc = PEEK(0xCB00);
    POKE(0xCB00, 0);                             /* a konyvtar mar be van allitva : nincs ujabb chdir */
    for (r = 0; r < nfiles; ++r) if (!fsize[r]) size_one(r);
    POKE(0xCB00, pc);                           /* (SD_PATH[0] = pc : a cc65 itt egy elavult mutatora irt) */
    strcpy(SD_NAME, sd_tmp);
    sd_bad = 0;
}
static void info_step_(void)                   /* az FTP-lista kovetkezo sora : meret, szurkites */
{
    unsigned char r = info_i++, pc;
    if (fsize[r] != 0xFFFC) return;
    SD_NAME[127] = 0; strcpy(sd_tmp, SD_NAME);
    pc = PEEK(0xCB00);
    POKE(0xCB00, 0);
    size_one(r);
    POKE(0xCB00, pc);
    strcpy(SD_NAME, sd_tmp);
    sd_bad = 0;
    clear_cells((unsigned char)(12 + r), 40, 24);
    draw_size(r);
    if (fgrey(r)) color_cells((unsigned char)(12 + r), 4, 31, (unsigned char)((dark_tone[theme_no] << 4) | (COL_PAGE & 15)));
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void info_step(void) { unsigned char o = ovl_cur; ovl_load(12); info_step_(); if (o) ovl_load(o); }     /* a valasztobol hivva : az overlay-t visszatolti */
#pragma code-name (push, "OVERLAY12")
#pragma rodata-name (push, "OVERLAY12")
static void rq_bck_(void)                      /* melyik listabeli fajlnak van .bck-ja (csak a valasztoban) : a beolvasaskor latott .bck-k hash-eibol */
{
    unsigned char i, j, pc = PEEK(0xCB00), ftp;
    unsigned h;
    char *e, *nm;
    memset(fbck, 0, MAXFILES);
    if (!pk_btn) return;
    ftp = sd_pk && lp_ftp();
    if (sd_pk) { SD_NAME[127] = 0; strcpy(sd_tmp, SD_NAME); }    /* (lezarva : nem lezart SD_NAME eseten a masolas tulirta az sbuf-ot, a visszamasolas a modul kodjat $C700-tol) a dokumentum neve: a vegen visszaall (FTP-nel az rq_sizes_ nem mentette el, a regi sd_tmp tartalom - a nev-atalakito puffer - irta felul az SD_NAME-et, es a Save azt a fajlt irta) */
    if (sd_pk) POKE(0xCB00, 0);                 /* a konyvtar mar be van allitva : nincs ujabb chdir */
    for (i = 0; i < nfiles; ++i) {
        if (sd_pk && fsize[i] >= 0xFFFD) continue;
        nm = sd_pk ? SD_NAME : cmdname;
        io_hide();
        strcpy(nm, sd_pk ? rawn[i] : names[i]);
        io_show();
        if (strlen(nm) > 122) continue;
        h = bck_hash(nm, !sd_pk);
        for (j = 0; j < bhn; ++j) if (bckh[j] == h) { fbck[i] = 1; break; }
        if (fbck[i] || !sd_pk || ftp) continue;
        e = strrchr(nm, '.');
        if (e && (e[1] | 0x20) >= 'c') continue;      /* az ABC-sorrendes listaban a .bck a fajl elott van (latta a beolvasas) : csak a 'bck'-nal korabbi kiterjesztes (vagy nincs) kell kulon vizsgalat */
        if (!e) e = nm + strlen(nm);
        strcpy(e, ".bck");
        if (!sd_open(1)) { sd_close(); fbck[i] = 1; }
    }
    if (sd_pk) {
        POKE(0xCB00, pc);
        strcpy(SD_NAME, sd_tmp);
        sd_bad = 0;
    }
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY9")
#pragma rodata-name (push, "OVERLAY9")
static const char fext[NFMT][4] = FEXT_INIT;
/* A belso betukodok 128..180 UTF-8 megfeleloje (ket bajt ; 0,0 : nincs ketbajtos) : az ekezetes fajlnevek mentesehez */
static const unsigned char u8t[53][2] = {
    {195,160}, {195,162}, {195,164}, {195,167}, {195,169}, {195,168}, {195,170}, {195,171}, {195,174}, {195,175}, {195,180}, {195,182}, {195,185}, {195,187}, {195,188}, {195,128}, {195,130}, {195,135}, {195,137}, {195,136}, {195,138}, {195,139}, {195,142}, {195,143}, {195,148}, {195,153}, {195,155}, {195,156}, {197,147}, {197,146}, {194,171}, {194,187}, {194,176}, {0,0}, {195,166}, {195,184}, {195,165}, {195,134}, {195,152}, {195,133}, {195,161}, {195,129}, {195,173}, {195,141}, {195,179}, {195,147}, {195,186}, {195,154}, {197,145}, {197,144}, {197,177}, {197,176}, {195,150}
};

/* Letezik-e az sd_cand nevu fajl az aktualis SD-mappaban ? (a teljes listat vegigolvassa) */
static unsigned char sd_exists(void)
{
    unsigned char f = 0;
    if (sd_dirbeg() == 0)
        while (!sd_dirnext()) if (!stricmp((char *)SD_ENT + 1, sd_cand)) f = 1;
    return f;
}
/* Uj nev kiterjesztese / letezes-ellenorzese (newname), jovahagyasok, a dokumentum uj neve. buf = outbuf+64. Vissza: 1 kesz, 0 a valaszto folytatodik. */
static unsigned char file_commit_(const char *title, unsigned char save, unsigned char newname)
{
    unsigned char i, c, ex = 1;
    char *e, *buf = (char *)outbuf + 64;
    e = strrchr(buf, '.');                      /* a kiterjesztes a formatumot koveti : x.txt-bol RTF mentesnel x.rtf lesz (es uj nevkent ellenorizzuk) */
#ifdef CMDMODE
    if (save && e && e[1]) { for (i = 0; i < NFMT && stricmp(e + 1, fext[i]); ++i) ; if (i == NFMT) pk_fm = 2; }    /* 26f-U : another ending : kept, as text */
#endif
    if (save && e && e[1] && stricmp(e + 1, fext[pk_fm]))                 /* csak mentesnel : nyitaskor a fajl neve marad */
        for (i = 0; i < NFMT; ++i) if (!stricmp(e + 1, fext[i])) { strcpy(e + 1, fext[pk_fm]); newname = 1; break; }
    if (newname) {
        e = strrchr(buf, '.');                  /* mindig van kiterjesztes : ha nincs, a formatumae */
        if ((!e || !e[1]) && strlen(buf) > 122) { message(title, S_SDLONG, 0, 0); return 0; }      /* a kiterjesztes mar nem fer a 127 bajtos nevbe */
        if (!e) { strcat(buf, "."); strcat(buf, fext[pk_fm]); }
        else if (!e[1]) strcat(buf, fext[pk_fm]);
        if (sd_pk) {
            for (i = 0, ex = 0; (c = (unsigned char)buf[i]) != 0 && ex < 125; ++i) {                /* az ex itt az irasi index (a hely a BSS-ben fogyott el) */
                if (c >= 0xC1 && c <= 0xDA) c -= 0x80;
                else if (c >= 0x41 && c <= 0x5A) c += 0x20;
                else if (c >= 0x80) {                                                 /* ekezetes betu : UTF-8 (ketbajtos) ; ha nincs ilyen, _ */
                    if (c < 181 && u8t[c - 128][0]) { sd_cand[ex] = (char)u8t[c - 128][0]; ++ex; c = u8t[c - 128][1]; }
                    else c = '_';
                }
                sd_cand[ex] = (char)c;                                             /* (nem sd_cand[ex++] : a cc65 az allando cimu tombnel a novelest az indexeles elott vegzi) */
                ++ex;
            }
            sd_cand[ex] = 0;
            if (buf[i]) { message(title, S_SDLONG, 0, 0); return 0; }       /* nem fer a 126 bajtos SD-nevbe (az ekezetes betu 2 bajt) : nem vagjuk le csendben */
            ex = sd_exists();
        } else {
            scan_dir(buf);
            ex = blk_old != 0;
        }
    }
    if (save && ex && !message(title, S_EXISTS, S_REPLACE, 1)) return 0;     /* felulirasi megerosites */
#ifdef CMDMODE
    if (save && pk_fm == 3 && doc_fmt != 3 && !message("Save as Markdown", "Colours, tables, pictures", "are lost. Save anyway?", 1)) return 0;
#endif
    if (save && pk_fm == 2 && has_fmt()                                       /* szoveg: a formazas elvesz */
        && !message(S_SAVETXT, S_TXTLOSS, S_TXTASK, 1)) return 0;
    strncpy(filename, buf, 16);                 /* a dokumentum uj neve (lemezen 16 jegyu ; SD-n a cimsor a SD_NAME-bol rajzol) */
    filename[16] = 0;
    if (sd_pk) strcpy(SD_NAME, sd_cand);
    sd_sel = sd_pk;
    fmt_sel = pk_fm;
    return 1;
}

#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY9")
#pragma rodata-name (push, "OVERLAY9")
/* Nev, verzio, keszitok (tobb sor, mint a message()-ben). */
static void about_(void)
{
    unsigned char r = DLG_ROW + 3;
#ifdef KBD_HU
#define AB_L 6
#else
#define AB_L 5
#endif
    dialog(AB_L + 8, S_ABOUT);
    put_text(DLG_X + 16, r++, S_ABOUT1, BOLD);
    put_text(DLG_X + 16, r++, S_ABOUT2, 0);
    put_text(DLG_X + 16, r++, S_ABOUT3, 0);
    put_text(DLG_X + 16, r++, S_ABOUT5, 0);
#ifdef KBD_HU
    put_text(DLG_X + 16, r++, S_ABOUT6, 0);
#endif
    put_text(DLG_X + 16, r, S_ABOUT4, 0);
    button(BTN_OK_X + 56, DLG_ROW + AB_L + 5, S_OK);
    for (;;) {
        poll_mouse();
        key = read_key();
        if (key == CR || key == 3 || on_button(BTN_OK_X + 56, DLG_ROW + AB_L + 5)) break;
    }
    dialog_close();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY10")
#pragma rodata-name (push, "OVERLAY10")
#endif
#ifdef REU
/* Billentyusapkak a menu jobb oldalan : fekete, lekerekitett sapka, 3x5 pontos fehér nagybetuk ; a szoveg betutipusatol fuggetlen. */
static const char kg_ch[] = "ACDEFHILMOPRSTU123456789=N/0";
static const unsigned kg_bits[] = {
    0x2BED, 0x3923, 0x6B6E, 0x79A7, 0x79A4, 0x5BED, 0x7497, 0x4927, 0x5FED, 0x2B6A, 0x6BA4, 0x6BAD, 0x388E, 0x7492, 0x5B6F,
    0x2C97, 0x62A7, 0x628E, 0x5BC9, 0x798E, 0x39AA, 0x7292, 0x2AAA, 0x2ACE, 0xE38, 0x6B6D, 0x12A4, 0x7B6F
};
#define capbuf ((unsigned char *)outbuf + 300)           /* 7 sor, soronkent 5 bajt */
static void setpx(unsigned char r, unsigned char p, unsigned char v)
{
    unsigned char *q = capbuf + r * 5 + (p >> 3), m = (unsigned char)(0x80 >> (p & 7));
    if (v) *q |= m; else *q &= (unsigned char)~m;
}
static void capblit(unsigned x, unsigned char row)
{
    unsigned char r, k;
    for (r = 0; r < 7; ++r)
        for (k = 0; k < 5; ++k)
            if (capbuf[r * 5 + k]) bm_or(ROWBASE(row) + (x & 0xFFF8u) + k * 8 + r, capbuf[r * 5 + k]);
}
static unsigned char kwid(const char *s)
{
    unsigned char w = 0, in = 0, c;
    while ((c = (unsigned char)*s++) != 0) {
        if (c == '+') { w += 6; in = 0; continue; }
        if (!in) { in = 1; w += 3; }
        w += c == '<' ? 6 : 4;
    }
    return w;
}
static void kdraw(unsigned x, unsigned char row, const char *s)
{
    unsigned char c, r, w, o, gx, gw, i;
    unsigned g;
    const char *t;
    while (*s) {
        memset(capbuf, 0, 35);
        o = (unsigned char)(x & 7);
        if (*s == '+') {
            for (i = 1; i < 4; ++i) setpx(3, o + i, 1);
            setpx(2, o + 2, 1);
            setpx(4, o + 2, 1);
            capblit(x, row);
            x += 6;
            ++s;
            continue;
        }
        w = 3;
        for (t = s; *t && *t != '+'; ++t) w += *t == '<' ? 6 : 4;
        for (r = 0; r < 7; ++r)
            for (c = 0; c < w; ++c)
                if (!((r == 0 || r == 6) && (c == 0 || c == w - 1))) setpx(r, o + c, 1);
        gx = o + 2;
        for (; s < t; ++s) {
            if (*s == '<') {
                for (r = 0; r < 5; ++r) for (c = 0; c < 5; ++c) if (((r == 2 ? 0x1F : r == 0 || r == 4 ? 0x04 : 0x08) >> (4 - c)) & 1) setpx(1 + r, gx + c, 0);
                gw = 5;
            } else {
                g = kg_bits[strchr(kg_ch, *s) - kg_ch];
                for (r = 0; r < 5; ++r) for (c = 0; c < 3; ++c) if ((g >> (14 - r * 3 - c)) & 1) setpx(1 + r, gx + c, 0);
                gw = 3;
            }
            gx += gw + 1;
        }
        capblit(x, row);
        x += w;
    }
}
#endif
static unsigned char run_menu_(unsigned char m)
{
    unsigned char n = 0, i, hover = 255, row, choice = 255, kb = menu_kb;
    unsigned x0 = menu_x[m], width = 0, t;
    const char *const *mi = menu_items[m], *const *mk = menu_keys[m];
    menu_kb = 0;
#ifdef REU
    menu_font(1);
#ifdef RTF
    if (!m) { mi = (const char *const *)RC_ITEMS; mk = (const char *const *)RC_KEYS; }       /* a File menu sorai az OVL17-bol (legutobbi fajlok) */
#endif
#endif
    while (mi[n]) {
#ifdef REU
        t = text_width(mi[n], 0) + kwid(mk[n]) + 16;
#else
        t = text_width(mi[n], 0) + text_width(mk[n], 0) + 16;
#endif
        if (t > width) width = t;
        ++n;
    }
    width = (width + 31) & 0xFFF8u;
    if (x0 + width + 8 > 320) x0 = 312 - width;
    xor_span(0, menu_x[m], menu_x[m + 1]);
    panel(1, n + 2, x0, width);                 /* une rangee vide en haut et en bas */
    for (i = 0; i < n; ++i) {
        row = 2 + i;
        put_text(x0 + 12, row, mi[i], 0);
#ifdef REU
        if (m == M_COLOR) ckey[5] = (char)('1' + i);
        kdraw(x0 + width - 8 - kwid(mk[i]), row, mk[i]);
#else
        put_text(x0 + width - 8 - text_width(mk[i], 0), row, mk[i], 0);
#endif
        if (m == 2 && i < 4 && ((i && (style & (1 << (i - 1)))) || (!i && !style)) && !has_selection()) {
            put_text(x0 + 4, row, "*", 0);
        }
#ifdef REU
        if (m == 2 && i == 7 && small_font) put_text(x0 + 4, row, "*", 0);
        if (m == 2 && i == 8 && fixed_on) put_text(x0 + 4, row, "*", 0);
        if (m == M_ALIGN && i == line_al(line_of(cursor))) put_text(x0 + 4, row, "*", 0);
        if (m == M_COLOR && i == (((style & 0x40) ? (style >> 3) : 0) & 7) && !has_selection()) put_text(x0 + 4, row, "*", 0);
#endif
#if defined(HUN) && defined(REU)
        if (m == M_HELP && ((i == 2 && sound_on) || i == 3)) put_text(x0 + 4, row, "*", 0);      /* i == 3 : a menu be van kapcsolva */
        if (m == 1 && i == 11 && overwrite) put_text(x0 + 4, row, "*", 0);
#elif defined(HUN)
        if (m == M_HELP && ((i == 2 && sound_on) || (i == 3 && overwrite) || i == 4)) put_text(x0 + 4, row, "*", 0);      /* i == 4 : a menu be van kapcsolva */
#elif defined(REU)
        if (m == M_HELP && ((i == 1 && sound_on) || i == 2)) put_text(x0 + 4, row, "*", 0);
#endif
    }
    if (kb) { hover = 0; xor_span(2, x0 + 2, x0 + width - 2); }
    for (;;) {
        poll_mouse();
        key = read_key();
        if (key == 3) break;
        row = mouse_y / 8;
        i = hover;
        if (!kb) i = (row >= 2 && row <= n + 1 && mouse_x >= x0 && mouse_x < x0 + width) ? row - 2 : 255;
        if (key == 0x11) i = hover + 1 >= n ? 0 : hover + 1;                /* 255 + 1 = 0 */
        if (key == 0x91) i = hover == 255 || !hover ? n - 1 : hover - 1;
        if (key == 0x9D || key == 0x1D) {
            t = key == 0x1D ? m + 1 : m + NMENUS - 1;
            menu_next = (t >= NMENUS ? t - NMENUS : t) + 1;
            break;
        }
        if ((key == ' ' || key == CR) && hover != 255) { choice = hover; break; }
        if (i != hover) {
            if (hover != 255) xor_span(hover + 2, x0 + 2, x0 + width - 2);
            if (i != 255) xor_span(i + 2, x0 + 2, x0 + width - 2);
            hover = i;
        }
        if (clicked) { choice = i; break; }
    }
    /* ne redessine que ce que le menu cachait */
#ifdef REU
    menu_font(0);
#endif
    shown_dirty = 255;
    page_colors(0);
    draw_menubar();
    draw_status();
    draw_lines(top, top + n + 2);
#ifdef REU
    draw_sbar();                                /* le menu a pu couvrir l'ascenseur */
#endif
    place_cursor();
    return choice;
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
#ifdef RTF
/* A legutobbi fajlok : a lista a /Flash/config/plume.cfg-ben (csak Ultimate), a nevek az outbuf+340-tol (16 bajt), a darabszam az outbuf[339]. Az OVL17 vegzi a fajlt. */
static unsigned char rc_op_(unsigned char op);
static unsigned char rc(unsigned char op) { ovl_load(17); return rc_op_(op); }
#ifdef CMDMODE
static void pos_io_(unsigned char save);
static void pos_io(unsigned char save) { ovl_load(17); pos_io_(save); }
#endif       /* 0 betoltes, 1 hozzaadas, 2..6 kivalasztas */
/* a visszaadott pont : a legutobbi fajlok 100 + a sorszamuk, a tobbi sor a kanonikus sorszam (RCN-nel feljebb csusznak) */
static unsigned char run_menu(unsigned char m)
{
    unsigned char c;
    if (!m) rc(0);
    ovl_load(10);
    c = run_menu_(m);
    if (!m && c >= 2 && c != 255) c = RC_MAP[c - 2];
    return c;
}
#define menu_go(m) do_menu(m, run_menu(m))
#else
static unsigned char run_menu(unsigned char m) { ovl_load(10); return run_menu_(m); }
#define menu_go(m) do_menu(m, run_menu(m))
#endif
static void about(void) { ovl_load(9); about_(); }
#else
#define run_menu run_menu_
#endif

#ifdef REU
extern unsigned char ovl_cur;
extern const unsigned char font_bits[];
#pragma code-name (push, "OVERLAY4")
static void font_fix_(void)
{
    unsigned char *w = (unsigned char *)font_width, *b = (unsigned char *)font_bits, W = w['W' - 32], i, r, sh;
    for (i = 0; i < 158; ++i) {
        sh = w[i] < W ? (W - w[i]) >> 1 : 0;
        if (sh) for (r = 0; r < 8; ++r) b[(unsigned)i * 8 + r] >>= sh;      /* a betu a fix cella kozepere */
        w[i] = W;
    }
}

#pragma code-name (pop)
#pragma code-name (push, "OVERLAY14")
/* A g pozicio bekezdesenek eleje (globalis) : visszafele olvas, 256 bajtos darabokban, legfeljebb 64 KB-ig ; 0xFFFFFFFF : nem talalta */
static dpos pstart_(dpos g, unsigned char full)
{
    unsigned char *buf = outbuf;
    dpos e = g, lim = full || g <= 65536UL ? 0 : g - 65536UL;
    unsigned n, i;
    while (e > lim) {
        n = e - lim > 256 ? 256 : (unsigned)(e - lim);
        e -= n;
        doc_read(buf, e, n);
        for (i = n; i; --i) if (buf[i - 1] == CR) return e + i;
    }
    return lim ? 0xFFFFFFFFUL : 0;
}
/* Gyorsbillentyuk : CTRL + N O S F A P (a menupontok), C= + F1 F3 F5 F7 : igazitas. Ket kod a matrixbol dol el : CTRL+S es HOME ($13), CTRL+F es CTRL+<- ($06). */
static unsigned char quick_key_(unsigned char k)
{
    unsigned char m = 0;
    if (k == 0x13 || k == 0x06 || k == 3 || k >= 0x89) m = modkeys();
    if (k == 0x01) return 1 + 8 + 5;                        /* CTRL+A : mindent kijelol (Edit, 5) */
    if (k == 0x18) return 1 + 8 + 2;                        /* CTRL+X : kivag */
    if (k == 0x16) return 1 + 8 + 4;                        /* CTRL+V : beillesztes */
    if (k == 3 && (m & 4)) return 1 + 8 + 3;                /* CTRL+C : masolas (a kodja azonos a RUN/STOP-ewal : a CTRL-t a matrixbol latjuk) */
    if (k == 0x0E) return 1 + 0 + 0;                        /* CTRL+N : uj (File, 0) */
    if (k == 0x0F) return 1 + 0 + 1;                        /* CTRL+O : megnyitas (File, 1) */
    if (k == 0x10) return 1 + 8 * M_PRINT + 0;              /* CTRL+P : nyomtatas */
    if (k == 0x13 && (m & 4)) return 1 + 0 + 5;             /* CTRL+S : mentes (File, 5) */
    if (k == 0x06 && !(m & 8)) return 1 + 8 + 6;            /* CTRL+F : kereses (Edit, 6 ; a CTRL+<- a temavaltas) */
    if (k >= 0x89 && (m & 2)) return 1 + 8 * M_ALIGN + (k - 0x89);   /* C= + F1 F3 F5 F7 : balra, kozepre, jobbra, sorkizart */
    return 0;
}
/* Az ablak elejen atnyulo bekezdes igazitasa (a bekezdes elso bajtja a REU-ban) */
static unsigned char win_align_(void)
{
    unsigned char b = 0;
    dpos ps = pstart_(win_base, 0);
    if (ps >= win_base) return 0;
    doc_read(&b, ps, 1);
    return AL_OF(b);
}
#pragma code-name (pop)
static dpos pstart(dpos g, unsigned char full) { unsigned char o = ovl_cur; dpos r; ovl_load(14); r = pstart_(g, full); if (o) ovl_load(o); return r; }
/* Kereses / csere ablak (alul, hogy felul latszodjon a szoveg) : a gomb szama (1 Find next, 2 Repl.+next, 3 Repl. all) vagy 0 (Cancel) ; az ablak bezarodik, a hivo vegzi a muveletet es ujranyitja */
#pragma code-name (push, "OVERLAY19")
#pragma rodata-name (push, "OVERLAY19")
/* RVS szoveget tartalmazo kijeloles : a kurzorral azonos sebessegu villogas */
static void sel_blink(void)
{
    if (!has_selection()) sel_rvs = sel_hide = 0;
    else if (sel_rvs && ((PEEK(0xA2) & 0x20) != 0) != sel_hide) {
        sel_hide = (PEEK(0xA2) & 0x20) != 0;
        draw_lines(line_of(sel_lo()), line_of(sel_hi()) > top + 9u ? top + 9u : line_of(sel_hi()));     /* az ablak alatti sorokat nem rajzoljuk ujra */
    }
}

#define FR_ROW 12
#define EDN(n) fr_ ## n
#define ED_ST 0x02F0                    /* a Find / Replace mezo szerkesztojenek allapota ($02F0-$02F5) */
#include "lined.h"
#undef EDN
#undef ED_ST
static unsigned char fr_ui_(void)
{
    unsigned char len, c, i, act, first = 1, *buf;
    unsigned n;
    *(unsigned char *)0x02F0 = (unsigned char)strlen(fr_f ? (char *)reptext : (char *)findtext);      /* a kurzor a mezo vegere */
    *(unsigned char *)0x02F1 = 0;
    for (;;) {
        if (first) {
            panel(FR_ROW, 12, 8, 304);
            put_text(24, FR_ROW + 1, S_FINDTTL, BOLD);
            put_text(24, FR_ROW + 3, S_FINDWHAT, 0);
            put_text(24, FR_ROW + 6, S_REPWHAT, 0);
            outline_box(FR_ROW + 2, 3, 104, 192);
            outline_box(FR_ROW + 5, 3, 104, 192);
            button_w(16, FR_ROW + 9, 64, S_FINDNEXT, 0);
            button_w(88, FR_ROW + 9, 64, S_REPNEXT, 0);
            button_w(160, FR_ROW + 9, 64, S_REPALL, 0);
            button_w(232, FR_ROW + 9, 64, S_CANCEL, 0);
            first = 0;
        }
        for (i = 0; i < 2; ++i) fr_show(i ? (char *)reptext : (char *)findtext, FR_ROW + 3 + i * 3, 112, 176, 0, i == fr_f);
        buf = fr_f ? reptext : findtext;
        len = (unsigned char)strlen((char *)buf);
        act = 0;
        do {
            poll_mouse();
            sel_blink();                               /* a talalat (kijeloles) villog, ha RVS szoveget tartalmaz */
            fr_blink(FR_ROW + 3 + fr_f * 3);
            key = read_key();
            if (clicked) {
                if (mouse_x >= 104 && mouse_x < 296 && mouse_y / 8 >= FR_ROW + 2 && mouse_y / 8 <= FR_ROW + 7) {
                    c = (unsigned char)(mouse_y / 8 >= FR_ROW + 5);
                    if (c != fr_f) { fr_f = c; key = 0x7F; }
                }
                if (on_button(16, FR_ROW + 9)) act = 1;
                if (on_button(88, FR_ROW + 9)) act = 2;
                if (on_button(160, FR_ROW + 9)) act = 3;
                if (on_button(232, FR_ROW + 9)) key = 3;
            }
        } while (!key && !act);
        if (key == 3) { dialog_close(); return 0; }
        if (key == CR) act = fr_f ? 2 : 1;
        if (act) {
            if (!strlen((char *)findtext)) continue;
            dialog_close();
            return act;
        }
        if (key == 9 || key == 0x11 || key == 0x91) { fr_f ^= 1; *(unsigned char *)0x02F0 = (unsigned char)strlen(fr_f ? (char *)reptext : (char *)findtext); *(unsigned char *)0x02F1 = 0; continue; }
        if (key >= 0x85 && key <= 0x8C && (PEEK(0x028D) & 2)) continue;       /* C= + F : igazitas a szerkesztoben, az ablakban nem csinal semmit */
        if (key == 0x8A || key == 0x16) {            /* beillesztes a vágolapról : stílusjelek nélkül, a sortörés szóköz */
            n = cliplen > 160 ? 160 : (unsigned)cliplen;
            if (!n) continue;                           /* ures vagolap : a 0 hosszu REU-atvitel 64 KB-ot masolna */
            reu_move(1, outbuf, c_base, n);              /* (a clip_io az OVL5-ben van : innen nem hivhato) */
            for (i = 0; i < n; ++i) {
                c = outbuf[i];
                if (IS_MARK(c) || (c < ' ' && c != CR)) continue;
                fr_edit((char *)buf, FMAX, 0, c == CR ? ' ' : c);
            }
            continue;
        }
        fr_edit((char *)buf, FMAX, key, translate(key));
    }
}
#ifdef CMDMODE
/* 26f-U Edit > Insert image... (the Upic's item 96) : the picture file raw into the next image slot (state 1 : the image tool
   decodes it) ; the document's file name and place stay. op 9 : before the chooser (the name, the place saved) ; then op = the
   chooser's answer (1 : a file). The chooser's title : the Upic leaves it in cr.title. Mailbox +$2F2 : the slot code, 0 cancelled, $FF not read. */
static void mb_raw(unsigned char fetch, void *mem, dpos ra, unsigned n);
static void ii_sv(unsigned char f)
{
    reu_move(f, SD_NAME, IIA(0x1F0000UL), 128);
    reu_move(f, filename, IIA(0x1F0080UL), 17);
    reu_move(f, sd_title, IIA(0x1F00A0UL), 28);
    reu_move(f, &dev, IIA(0x1F00C0UL), 1);
    reu_move(f, &sd_on, IIA(0x1F00C1UL), 1);
}
static void ii_(unsigned char op)
{
    unsigned char r = 0, h[7];
    int k;
    dpos a0, len = 0;
    if (op == 9) { ii_sv(0); return; }
    if (op == 1) {
        sd_on = sd_sel;
        r = 0xFF;
        if (rimg < 0x1F) rimg = 0x1F;
        a0 = rraw[0] | (unsigned)rraw[1] << 8 | (dpos)rraw[2] << 16;
        if (rimg < 0x7E && fo_r(filename) == 0) {
            while ((k = fr(outbuf, 256)) > 0) {
                if (a0 + len + k > 0x200000UL) { len = 0; break; }
                reu_move(0, outbuf, IIA(0x200000UL) + a0 + len, k);
                len += k;
                if (k < 256) break;
            }
            fc();
            if (len) {
                r = ++rimg;
                h[0] = 1;
                memcpy(h + 1, rraw, 3);
                memcpy(h + 4, &len, 3);
                reu_move(0, h, IIA(0x1F40UL) + (dpos)(r - 0x20) * 0x2000, 7);
                a0 += len;
                memcpy(rraw, &a0, 3);
            }
        }
    }
    mb_raw(0, &r, 0x0302F2UL, 1);               /* (MB_A + $2F2) */
    ii_sv(1);
}
#endif
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY16")
#pragma rodata-name (push, "OVERLAY16")
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY16")
#pragma rodata-name (push, "OVERLAY16")
#ifdef CMDMODE
/* 26f-U : a table as an RTF table. g : its first border line ($BE n w1..wn CR). Each row : \trowd, the cells' borders and
   right edges (a unit of the width = 118 twips), then each cell : \intbl + its pieces from the row's content lines
   ($BF piece $BF piece .. CR), joined, \cell ; \row. The lines are read again for every cell (doc_read). */
#define TLB (outbuf + 362)                      /* a line read (86 bytes ; the output stays below 362, the progress bar uses $0400) */
#define TLC (outbuf + 450)                      /* its pieces read (32) */
/* (tu_w : the resident ucode now) */
static unsigned char tl_n;
static dpos tline(dpos g)                       /* the line at g -> TLB (tl_n bytes, the CR not) ; the place after it */
{
    dpos tot = doc_total();
    unsigned char k, j;
    tl_n = 0;
    while (g < tot) {
        k = tot - g > 32 ? 32 : (unsigned char)(tot - g);
        doc_read(TLC, g, k);
        for (j = 0; j < k; ++j) {
            ++g;
            if (TLC[j] == CR) return g;
            if (tl_n < 86) { TLB[tl_n] = TLC[j]; ++tl_n; }      /* (two statements : cc65 -Or indexed this with the new tl_n) */
        }
    }
    return g;
}
static unsigned char *tw(unsigned char *o, const char *s)
{
    while (*s) *o++ = *s++;
    if (o > outbuf + 300) { rtf_put((unsigned)(o - outbuf)); o = outbuf; }
    return o;
}
#define tr_b rctab                              /* (the RTF reader's colour table : free while saving) */
static unsigned char *to_, tq, tr_n;   /* tq : a cell : 0 its start, 1 a formula cell's result (kept in tr_b),
                                                   2 text, 4 after its space, 5 the formula (a field : Word's formula) */
static void tpiece(dpos g, unsigned char i)    /* piece i of the content line at g (after its (i+1)th $BF) -> to_, read in
                                                  32-byte parts : any length */
{
    dpos tot = doc_total();
    unsigned char k, j, c = 0, *o = to_;
    unsigned u;
    while (g < tot) {
        k = tot - g > 32 ? 32 : (unsigned char)(tot - g);
        doc_read(TLC, g, k);
        for (j = 0; j < k; ++j) {
            ++g;
            u = TLC[j];
            if (u == CR) { to_ = o; return; }
            if (u == 0xBF) { if (c == i + 1) { to_ = o; return; } ++c; continue; }
            if (c != i + 1) continue;
            if (IS_MARK(u) || u < 32) continue;
            if (tq != 2 && tq != 5) {           /* (a formula cell "=result =formula" : {\field{\*\fldinst =formula}
                                                   {\fldrslt  result}} - the result kept until the formula is out) */
                if (!tq) { tq = u == '=' ? 1 : 2; if (tq == 1) continue; }
                else if (tq == 1) {             /* (the result : with the spaces of its thousands, and one before the formula) */
                    if (u != '=') { if (tr_n < sizeof rctab) tr_b[tr_n++] = (unsigned char)u; continue; }
                    if (tr_n) --tr_n;
                    o = tw(o, "{\\field{\\*\\fldinst ");
                    tq = 5;
                }
            }
            if (o > outbuf + 300) { rtf_put((unsigned)(o - outbuf)); o = outbuf; }
            if (u >= 128) {
                u = u - 128u < 62 ? ucode[u - 128] : '?';
                *o++ = '\\'; *o++ = 'u';
                o = (unsigned char *)utoa_simple((char *)o, u);
                *o++ = '?';
            } else {
                if (u == '\\' || u == '{' || u == '}') *o++ = '\\';
                *o++ = (unsigned char)u;
            }
        }
    }
    to_ = o;
}
static dpos tbl_rtf(dpos g)
{
    dpos tot = doc_total(), e, nb;
    unsigned char n, w[10], i, j, m, c, *o = outbuf;
    unsigned x;
    e = tline(g);
    n = TLB[1] - 0x20;
    if (n < 1 || n > 10 || tl_n < n + 2) return e;
    for (i = 0; i < n; ++i) w[i] = TLB[2 + i] - 0x20;
    for (;;) {
        m = 0;                                  /* the row's content lines : after this border, up to the next one */
        nb = e;
        while (nb < tot) {
            e = tline(nb);                      /* (the line read whole : its first byte) */
            if (!tl_n || TLB[0] != 0xBF) break;
            if (m < 24) { tls[m] = nb; ++m; }
            nb = e;
        }
        if (!m) { e = nb; break; }              /* (no row : the table's last border line ; the place after it : the
                                                   next line's start, not its end) */
        o = tw(o, "\\trowd\\trgaph60");
        x = 0;
        for (i = 0; i < n; ++i) {
            x += w[i] * 118;
            o = tw(o, "\\clbrdrt\\brdrs\\clbrdrl\\brdrs\\clbrdrb\\brdrs\\clbrdrr\\brdrs\\cellx");
            o = (unsigned char *)utoa_simple((char *)o, x);
        }
        o = tw(o, "\n");
        for (i = 0; i < n; ++i) {
            o = tw(o, "\\pard\\intbl ");
            to_ = o;
            tq = tr_n = 0;
            for (j = 0; j < m; ++j) tpiece(tls[j], i);
            o = to_;
            if (tq != 2) {                      /* a formula : its result field ; none : the result alone */
                if (tq == 5) o = tw(o, "}{\\fldrslt   ");      /* (two spaces : the mark of our own field when read back) */
                for (c = 0; c < tr_n; ++c) *o++ = tr_b[c];
                if (tq == 5) o = tw(o, "}}");
            }
            o = tw(o, "\\cell ");
        }
        o = tw(o, "\\row\n");
        e = tline(nb);                          /* the border under the row */
    }
    o = tw(o, "\\pard\n");
    rtf_put((unsigned)(o - outbuf));
    return e;
}
#endif
/* Kereses (kis/nagybetu es stilusjelek nelkul) es csere. */
static dpos fms, fme;
static unsigned char lower(unsigned char c)
{
    return (c >= 'A' && c <= 'Z') ? c + 32 : c;
}
/* Az egesz dokumentumban (globalis helyek), 256 bajtos darabokban 128 bajt atfedessel (legfeljebb ~120 karakter). */
static unsigned char find_range(dpos from, dpos to, unsigned char len)
{
    dpos g, tot = doc_total();
    unsigned n, i, q;
    unsigned char k;
    if (to > tot) to = tot;
    for (g = from; g < to; g += 128) {
        n = tot - g > 256 ? 256 : (unsigned)(tot - g);
        doc_read(fbuf, g, n);
        for (i = 0; i < 128 && g + i < to; ++i) {
            if (IS_MARK(fbuf[i])) continue;
            for (k = 0, q = i; k < len && q < n; ++q) {
                if (IS_MARK(fbuf[q])) continue;
                if (lower(fbuf[q]) != lower(findtext[k])) break;
                ++k;
            }
            if (k == len) { fms = g + i; fme = g + q; return 1; }
        }
    }
    return 0;
}
/* A kovetkezo talalat kijelolese ; 0, ha nincs. */
/* ctx : az ablakbol hivva, a talalat a kepernyo felso reszen jelenjen meg */
static unsigned char find_one(unsigned char ctx)
{
    unsigned char len = (unsigned char)strlen((char *)findtext);
    unsigned k;
    dpos start = win_base + (has_selection() ? sel_hi() : cursor);
    if (!len) return 0;
    if (!find_range(start, 0xFFFFFFFFUL, len) && !find_range(0, start + 1, len)) return 0;
    if (fms < win_base || fme > win_base + doclen) {
        goto_global(fms, fme);
        anchor = NOSEL;
        cursor = top = 0;
        draw_text_area();
    }
    set_selection((unsigned)(fms - win_base), (unsigned)(fme - win_base));
    maybe_slide();
    draw_text_area();
    if (ctx) {
        k = line_of(cursor);
        if (k < top || k > top + 8) { top = k > 3 ? k - 3 : 0; draw_text_area(); place_cursor(); }
    }
    return 1;
}
/* A kijeloles pontosan a keresett szoveg ? */
static unsigned char sel_is_match(void)
{
    unsigned p, b = sel_hi();
    unsigned char k = 0;
    if (!has_selection()) return 0;
    for (p = sel_lo(); p < b; ++p) {
        if (IS_MARK(text[p])) continue;
        if (!findtext[k] || lower(text[p]) != lower(findtext[k])) return 0;
        ++k;
    }
    return k && !findtext[k];
}
/* [a, b) lecserelese a csere-szovegre, a talalat elso betujenek stilusaval ; a kurzor a csere vegere kerul. */
static unsigned char repl_range(unsigned a, unsigned b)
{
    unsigned char *q = outbuf + 300, n = 0, here, st, after, m = (unsigned char)strlen((char *)reptext);
    unsigned p0 = a;
    while (p0 < b && IS_MARK(text[p0])) ++p0;
    here = style_before(a);
    st = style_before(p0);
    after = style_before(b);
    if (st != here) q[n++] = MARK(st);
    memcpy(q + n, reptext, m);
    n += m;
    if (after != st && b < doclen && !IS_MARK(text[b])) q[n++] = MARK(after);
    anchor = NOSEL;
    cursor = a;
    if (!replace(a, b, q, n, 0)) return 0;
    cursor = a + (st != here) + m;
    return 1;
}
static void repl_all(void)
{
    static dpos pos;
    static unsigned cnt;
    unsigned char len = (unsigned char)strlen((char *)findtext);
    char *m = (char *)outbuf + 100;
    cnt = 0;
    pos = 0;
    quiet = 1;
    pg_begin("", doc_total() + 1);
    while (find_range(pos, 0xFFFFFFFFUL, len)) {
        if (cnt == 50) jr_off = 1;                               /* sok csere : nincs naplo (gyorsabb), a vegen az undo-elozmeny torlodik */
        for (; pos + 1000 < fms; pos += 1000) pg_add(1000);
        goto_global(fms, fme);
        if (!repl_range((unsigned)(fms - win_base), (unsigned)(fme - win_base))) break;
        ++cnt;
        pos = win_base + cursor;
    }
    pg_end();
    if (cnt > 50) { jr_off = 0; jr_clear(); }
    quiet = 0;
    anchor = NOSEL;
    layout_all();
    redraw_all();
    cursor_moved();
    if (!cnt) { message(S_FIND, S_NOTFOUND, 0, 0); return; }
    strcpy(utoa_simple(m, cnt), S_REPDONE);
    message(S_FIND, m, 0, 0);
}
static void fr_do_(unsigned char a)
{
    if (a == 3) { repl_all(); return; }                          /* a 0 : Find next az Edit menubol */
    if (!findtext[0]) return;
    if (a == 2 && sel_is_match()) repl_range(sel_lo(), sel_hi());
    if (!find_one(a)) message(S_FIND, S_NOTFOUND, 0, 0);
}
#pragma rodata-name (pop)
#pragma code-name (pop)

/* ---- Legutobbi fajlok (OVL17) : /Flash/config/plume.cfg (Ultimate), fejlec 2 bajt (A5, darabszam) + 5 rekord x 128 bajt :
   [0..13] megjeleno nev (szoveg-kodok, 13 jel + 0), [16..127] teljes utvonal (nyers bajtok, 0-val zarva). A fajl a REU suf_end cimen (a gyorsmasolo-terulet). ---- */
#ifdef RTF
#pragma code-name (push, "OVERLAY17")
#pragma rodata-name (push, "OVERLAY17")
/* A hosszu SD-utvonal kezelese (LPATH) : a resident kod ezen at hivja (lp) ; az lp_sync masolata (az OVL7-ben is megvan) */
static void lp_sync_(void)
{
    unsigned char c, i, j;
    io_hide();
    if (strlen(LPATH) <= 63) { strcpy(SD_PATH, LPATH); io_show(); return; }
    io_show();
    SD_PATH[0] = '/';
    SD_PATH[1] = 0;
    sd_chdir();
    for (i = 1;;) {
        io_hide();
        for (j = 0; (c = (unsigned char)LPATH[i]) != 0 && c != '/'; ++i) { SD_PATH[j] = (char)c; ++j; }
        SD_PATH[j] = 0;
        if (c) ++i;
        io_show();
        if (!j) break;
        sd_chdir();
        if (!c) break;
    }
    SD_PATH[0] = 0;
}
/* 0 torles, 1 mentes, 2 visszaallitas (+ a modul munkamappaja), 3 gyoker ha meg nincs, 4 gyoker, 5 gyoker-e */
static unsigned char lp_op_(unsigned char op)
{
    unsigned char r = 0;
    io_hide();
    if (op == 0) LPATH[0] = 0;
    else if (op == 1) memcpy(LPATH_SV, LPATH, 256);
    else if (op == 2) memcpy(LPATH, LPATH_SV, 256);
    else if (op == 5) r = LPATH[1] == 0;
    else if (op == 3 && LPATH[0]) op = 0;
    else if (op == 3 || op == 4) strcpy(LPATH, "/");
    io_show();
    if (op == 2 || op == 3 || op == 4) lp_sync_();
    return r;
}
#define RC_MAGIC 0xA5
#define RC_REC   128
#define RC_SZ    (2 + 5 * RC_REC)
#define RC_NEW   (suf_end + 0x400UL)
#define RC_BAK   outbuf                          /* 64 : az SD_PATH mentese (az SD_NAME-e az sd_tmp-ben) */
#define RC_TMP   (outbuf + 128)                  /* 128 : az uj / a kivalasztott rekord */
#define RC_TMP2  (outbuf + 256)                  /* 128 : a regi rekord ; elotte a nev atalakitasanak puffere */
#define RC_H     (outbuf + 384)
static const char rc_dir[] = "/Flash/config", rc_nm[] = "plume.cfg";
/* Ora a menusorban a PlumE felirat elott : az Ultimate valos ideje (UCI GET_TIME, "YYYY/MM/DD HH:MM:SS" az SD_ENT-ben) ; kb. 5 mp-enkent kerdezzuk, es csak a perc valtozasakor rajzolunk ujra */
static void clock_draw_(void)
{
    unsigned x;
    clk_t = PEEK(0xA2);
    if (sd_time()) return;
    if (clk_hh[0] == (char)SD_ENT[11] && clk_hh[1] == (char)SD_ENT[12] && clk_mm[0] == (char)SD_ENT[14] && clk_mm[1] == (char)SD_ENT[15]) return;
    clk_hh[0] = (char)SD_ENT[11]; clk_hh[1] = (char)SD_ENT[12];
    clk_mm[0] = (char)SD_ENT[14]; clk_mm[1] = (char)SD_ENT[15];
    menu_font(1);
    clear_cells(0, 232, 40);
    put_text(236, 0, clk_hh, 0);
    x = 236 + text_width("00", 0) + 1;              /* a ':' ket pontja kezzel : a szamjegyek (1..6. sor) kozepere */
    bm_or(ROWBASE(0) + (x & 0xFFF8u) + 2, (unsigned char)(0x80 >> (x & 7)));
    bm_or(ROWBASE(0) + (x & 0xFFF8u) + 5, (unsigned char)(0x80 >> (x & 7)));
    put_text(236 + text_width("00", 0) + 6, 0, clk_mm, 0);
    menu_font(0);
}
static void rc_enter(void)
{
    memcpy(RC_BAK, SD_PATH, 64);
    memcpy(sd_tmp, SD_NAME, 128);
    strcpy(SD_PATH, rc_dir);
    strcpy(SD_NAME, rc_nm);
}
static void rc_leave(void)
{
    memcpy(SD_PATH, RC_BAK, 64);
    memcpy(SD_NAME, sd_tmp, 128);
}
/* A fajl beolvasasa a REU-ba ; 1, ha ervenyes (RCN : darabszam) */
static unsigned char rc_read(void)
{
    RCN = 0;
    RC_H[2] = 0;
    rc_enter();
    if (!sd_open(1)) {
        if (!sd_size() && SD_SIZE >= 2 && SD_SIZE <= RC_SZ) {
            SD_REU = suf_end + REU_RB;
            SD_RLEN = SD_SIZE;
            RC_H[2] = !sd_loadreu();
        }
        sd_close();
    }
    rc_leave();
    if (!RC_H[2]) return 0;
    reu_move(1, RC_H, suf_end, 2);
    if (RC_H[0] != RC_MAGIC || RC_H[1] > 5) return 0;
    RCN = RC_H[1];
    return 1;
}
/* Az utvonal / nev megjelenitese : UTF-8 -> belso betukod, legfeljebb n jel (hosszabbnal az eleje ~ a vege) ; d >= n + 1 bajt */
/* A legutobbi fajl hozzaadasa a lista elejere (az aktualis dokumentum : LPATH + SD_NAME) */
static void rc_add_(void)
{
    unsigned char k, cnt = 1, n0;
    unsigned n;
    char *p = (char *)RC_TMP + 16;
    if (!sd_ok || !sd_on || !SD_PATH[0]) return;         /* csak az SD / FTP dokumentumok ; hosszu utvonal (ures SD_PATH) : nem nyulunk a munkamappahoz */
    memset(RC_TMP, 0, RC_REC);
    io_hide();
    n = strlen(LPATH);
    if (n < 100) strcpy(p, LPATH);
    io_show();
    if (n >= 100 || n + strlen(SD_NAME) + 2 > RC_REC - 16) return;
    if (n > 1) strcat(p, "/");
    strcat(p, SD_NAME);
    conv_text((char *)RC_TMP, SD_NAME, 13);
    rc_read();
    n0 = RCN;
    if (n0) {
        reu_move(1, RC_TMP2, suf_end + 2, RC_REC);
        if (!strcmp((char *)RC_TMP2 + 16, p)) return;     /* mar az elso : nincs iras */
    }
    reu_move(0, RC_TMP, RC_NEW + 2, RC_REC);
    for (k = 0; k < n0 && cnt < 5; ++k) {
        reu_move(1, RC_TMP2, suf_end + 2 + (dpos)RC_REC * k, RC_REC);
        if (!strcmp((char *)RC_TMP2 + 16, p)) continue;
        reu_move(0, RC_TMP2, RC_NEW + 2 + (dpos)RC_REC * cnt, RC_REC);
        ++cnt;
    }
    RC_H[0] = RC_MAGIC;
    RC_H[1] = cnt;
    reu_move(0, RC_H, RC_NEW, 2);
    rc_enter();
    SD_REU = RC_NEW + REU_RB;
    SD_RLEN = 2 + (dpos)RC_REC * cnt;
    if (!sd_open(0x0A)) { sd_savereu(); sd_close(); }
    rc_leave();
}
/* A File menu sorai a RAM-ban : New, Open, a legutobbiak (behuzva), Reload, Reload+.bck, Quick save, Save, Save as */
static void rc_rows(void)
{
    const char **pi = (const char **)RC_ITEMS, **pk = (const char **)RC_KEYS;
    unsigned char i, c;
    pi[0] = ms_S_NEW;   pk[0] = ms_CTRL_N;
    pi[1] = ms_S_OPEN;  pk[1] = ms_CTRL_O;
    for (i = 0; i < RCN; ++i) { pi[2 + i] = RCNAME(i); pk[2 + i] = ms_empty; RC_MAP[i] = 100 + i; }
    for (c = 2; c < 7; ++c) RC_MAP[RCN + c - 2] = c;
    i += 2;
    pi[i] = ms_S_RELOAD;  pk[i] = ms_empty;  ++i;
    pi[i] = ms_S_RELOADB; pk[i] = ms_empty;  ++i;
    pi[i] = ms_S_QSAVE;   pk[i] = ms_F1;     ++i;
    pi[i] = ms_S_SAVE;    pk[i] = ms_CTRL_S; ++i;
    pi[i] = ms_S_SAVEAS;  pk[i] = ms_empty;  ++i;
    pi[i] = pk[i] = 0;
}
/* 0 : a File menu sorainak felepitese (a lista betoltese) ; 1 : hozzaadas ; 2..6 : a (op-2). bejegyzes kivalasztasa (a mappa az LPATH_SV-be,
   a nev az SD_NAME-be / sd_cand-ba / filename-be) */
#ifdef CMDMODE
/* 26e-U : the picture position set with CTRL + F1..F7 (2 bytes, the mailbox $2F0) <-> /Flash/config/plumeu.cfg */
static const char pu_nm[] = "plumeu.cfg";
static void pos_io_(unsigned char save)
{
    rc_enter();
    strcpy(SD_NAME, pu_nm);
    SD_REU = 0x0302E0UL;                        /* (MB_A + $2E0, a fizikai cim) */
    SD_RLEN = 4;                                /* (26f-U : the picture position, the Prefs ; an old file : 2) */
    if (save) { if (!sd_open(0x0A)) { sd_savereu(); sd_close(); } }
    else if (!sd_open(1)) { if (!sd_size() && (SD_SIZE == 2 || SD_SIZE == 4)) { SD_RLEN = (unsigned)SD_SIZE; sd_loadreu(); } sd_close(); }
    rc_leave();
    mb_raw(1, pf_last, 0x0302E0UL, 4);         /* (what the file holds now : saved again when the Upic's differs) */
}
#endif
static unsigned char rc_op_(unsigned char op)
{
    unsigned char i, c;
    char *e, *p = (char *)RC_TMP + 16;
    c = sd_ok && !(sd_on && !SD_PATH[0]);                /* csak Ultimate ; hosszu utvonal (ures SD_PATH) : nem nyulunk a munkamappahoz */
    if (op == 0) {
        RCN = 0;
        if (c && rc_read())
            for (i = 0; i < RCN; ++i) {
                reu_move(1, RC_TMP, suf_end + 2 + (dpos)RC_REC * i, RC_REC);       /* a megjeleno nev az utvonal vege (a rekord elso 16 bajtja a regi, 13 jegyu nev) */
                e = strrchr((char *)RC_TMP + 16, '/');
                conv_text(RCNAME(i) + 2, e ? e + 1 : (char *)RC_TMP + 16, 25);
                RCNAME(i)[0] = RCNAME(i)[1] = ' ';
            }
        rc_rows();
        return 1;
    }
    if (!c) return 0;
    if (op == 1) { rc_add_(); return 0; }
    if (!rc_read() || op - 2 >= RCN) return 0;
    reu_move(1, RC_TMP, suf_end + 2 + (dpos)RC_REC * (op - 2), RC_REC);
    e = strrchr(p, '/');
    if (!e || !e[1]) return 0;
    io_hide();
    if (e == p) strcpy(LPATH_SV, "/");
    else { memcpy(LPATH_SV, p, (unsigned)(e - p)); LPATH_SV[e - p] = 0; }
    io_show();
    strcpy(SD_NAME, e + 1);
    e = SD_NAME - 1;                                     /* innen a nevet az SD_NAME-bol olvassuk : az sd_cand (outbuf+192) az RC_TMP-vel atfed, ket atfedo strcpy vegtelen ciklus */
    strcpy(sd_cand, SD_NAME);
    for (i = 0; i < 16 && e[1 + i]; ++i) {               /* a megjeleno nev (PETSCII, 16 jegy) */
        c = (unsigned char)e[1 + i];
        if (c >= 'a' && c <= 'z') c -= 0x20;
        else if (c >= 'A' && c <= 'Z') c += 0x80;
        else if (c >= 0x80) c = '_';
        filename[i] = (char)c;
    }
    filename[i] = 0;
    sd_sel = 1;
    return 1;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#endif
#pragma code-name (push, "OVERLAY15")
static dpos gcg;                                /* a kurzor globalis helye az igazitas alatt */
static void gshift(unsigned q, signed char d)   /* beszuras (+1) / torles (-1) a q ablak-helyen : a kurzor es a kijeloles horgonya csuszik */
{
    dpos at = win_base + q;
    if (d > 0 ? gcg >= at : gcg > at) gcg += d;
    if (anchor != NOSEL && (d > 0 ? agl >= at : agl > at)) agl += d;
}
/* Az erintett bekezdesek (kijeloles vagy a kurzor) igazitasa : az elso bajt a bekezdes elejen. Hatulrol elore (hogy a helyek ne csusszanak) ;
   az ablakon belul 16 bites poziciokkal (gyors), globalis szamitas csak ablakvaltaskor ; rajzolas nelkul (quiet), a vegen egyszer rajzol. */
static void set_align_(unsigned char al)
{
    dpos glo = sel_lo_g(), g = sel_hi_g(), b2;
    unsigned p, q, lo_w, pp;
    unsigned char lo_in;
    unsigned char c = al == 1 ? AL_C : al == 2 ? AL_R : al == 3 ? AL_J : 0, cur, sel = anchor != NOSEL, skip = 0, big, fin = 0;
    gcg = win_base + cursor;
    if (!sel) glo = g = gcg; else if (g > glo) --g;
    big = g - glo > 4000;
    quiet = 1;
    if (big) { pg_begin("", (g - glo) * PGK); jr_off = 1; }          /* nagy kijeloles : nincs naplo (gyorsabb), a vegen az undo-elozmeny torlodik */
    while (!fin) {
        if (g < win_base || g > win_base + doclen) {
            relocate(para_start(g > 2000 ? g - 2000 : 0));       /* a pull_tail csak ~2650 bajtig tolt : a g az ablakban marad, kiveve hosszu bekezdesnel */
            if (g > win_base + doclen) {                         /* hosszu bekezdes : az ablak a g bekezdesenek elejere all */
                b2 = pstart(g, 0);
                if (b2 == 0xFFFFFFFFUL) { ++skip; b2 = pstart(g, 1); if (b2 <= glo) fin = 1; else g = b2 - 1; continue; }
                relocate(b2);
                lo_in = glo >= win_base;
                lo_w = glo > win_base ? (unsigned)(glo - win_base) : 0;
                q = p = pp = 0;
                g = b2 - 1;
                if (b2 <= glo) fin = 1;
                goto apply;
            }
        }
        lo_in = glo >= win_base;
        lo_w = glo > win_base ? (unsigned)(glo - win_base) : 0;
        p = pp = (unsigned)(g - win_base);
        for (;;) {
            q = p;
            while (q && text[q - 1] != CR) --q;
            if (!q && win_base) {                                     /* a bekezdes az ablak elott kezdodhet */
                b2 = pstart(win_base, 0);
                if (b2 == 0xFFFFFFFFUL) {                             /* 64 KB-nal hosszabb : nem igazitjuk, de megkeressuk az elejet */
                    ++skip;
                    b2 = pstart(win_base, 1);
                    if (b2 <= glo) fin = 1; else g = b2 - 1;
                    break;
                }
                if (b2 < win_base) {
                    relocate(b2);                                         /* az ablak a bekezdes elejen kezdodik */
                    q = 0;
                    lo_in = glo >= win_base;
                    lo_w = glo > win_base ? (unsigned)(glo - win_base) : 0;
                    g = b2 - 1;
                    if (b2 <= glo) fin = 1;
                    goto apply;
                }
            }
            if (lo_in && q <= lo_w) fin = 1;
            if (!q) g = win_base - 1;
        apply:
            cur = (q < doclen && IS_AL(text[q])) ? text[q] : 0;
            if (cur != c) {
                if (!c) {
                    if (!replace(q, q + 1, &c, 0, 0)) { fin = 1; break; }
                    gshift(q, -1);
                } else if (cur) {
                    if (!replace(q, q + 1, &c, 1, 0)) { fin = 1; break; }
                } else {
                    if (!replace(q, q, &c, 1, 0)) { fin = 1; break; }
                    gshift(q, 1);
                }
            }
            if (big) { pg_add((pp - q > 1000 ? 1000 : pp - q) << 6); pp = q; }
            if (fin || !q) break;
            p = q - 1;
        }
    }
    if (big) { pg_end(); jr_off = 0; jr_clear(); }
    quiet = 0;
    if (gcg < win_base || gcg > win_base + doclen) relocate(para_start(gcg > 400 ? gcg - 400 : 0));
    cursor = (unsigned)(gcg - win_base);
    if (sel) anchor_fix();
    layout_all();
    redraw_all();
    cursor_moved();
    if (skip) message(S_MENUA, S_ALSKIP, 0, 0);
}
#pragma code-name (pop)
static unsigned char win_align(void) { unsigned char o = ovl_cur, r; ovl_load(14); r = win_align_(); if (o) ovl_load(o); return r; }
static unsigned char quick_key(unsigned char k) { unsigned char o = ovl_cur, r; ovl_load(14); r = quick_key_(k); if (o) ovl_load(o); return r; }
static void set_align(unsigned char al) { unsigned char o = ovl_cur; ovl_load(15); set_align_(al); if (o) ovl_load(o); }
static void font_fix(void) { unsigned char o = ovl_cur; ovl_load(4); font_fix_(); if (o) ovl_load(o); }
#endif
#ifdef REU
#pragma code-name (push, "OVERLAY3")
#pragma rodata-name (push, "OVERLAY3")
static void set_small_(unsigned char on)
{
    small_font = on;
    ix_reset();                                 /* a sortores megvaltozott : az index ujraepul */
    font_load(on);                              /* a betutabla a cartridge 59. / 60. bankjabol */
    if (fixed_on) font_fix();                   /* allando szelesseg : minden betu olyan szeles, mint a W, es a cella kozepere kerul */
    anchor = NOSEL;
    layout_all();
    if (win_base) { lines_before = win_base / bpl_est; lines_exact = 0; }
    top = line_of(cursor);                      /* a kurzor sora legyen a kepernyo tetejen */
    if (top >= 3) top -= 3; else top = 0;
    draw_status();
    redraw_all();
    cursor_moved();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void set_small(unsigned char on) { ovl_load(3); set_small_(on); }
#endif

static void do_menu(unsigned char m, unsigned char item)
{
    if (item == 255) return;
#ifdef RTF
    if (item >= 100) { rc_k = item - 100; open_doc(); rc_k = 255; return; }
#endif
    switch (m) {
    case 0:
#ifdef REU
        if (item == 0 && leave_ok(S_NEW)) { new_doc(); redraw_all(); }
#else
        if (item == 0 && (!dirty || message(S_NEW, S_LOSE, 0, 1))) { new_doc(); redraw_all(); }
#endif
        if (item == 1) open_doc();
#ifdef RTF
        if (item == 2) reload_doc(0);           /* le fichier du disque / de la SD, sans le .bck */
        if (item == 3) reload_doc(1);           /* le fichier et son .bck */
        if (item == 4) f1_save();               /* sauvegarde rapide */
        if (item == 5) save_doc();              /* enregistrement complet */
        if (item == 6) save_as();
#else
        if (item == 2) save_doc();
        if (item == 3 && ask_filename()) save_doc();
#endif
        break;
    case 1:
#ifdef REU
        if (item == 0) { undo(); cursor_moved(); }
        if (item == 1) { redo(); cursor_moved(); }
        if (item == 2) cut_selection();
        if (item == 3) copy_selection();
        if (item == 4) paste();
        if (item == 5) select_all();
        if (item == 6) find_dialog();
        if (item == 7) find_next();
        if (item == 8) handle_key(0x94);        /* torles elore */
        if (item == 9) handle_key(0x13);        /* Home : sor eleje / vege */
        if (item == 10) handle_key(0x09);       /* Tab : negy szokoz */
#ifdef HUN
        if (item == 11) { overwrite ^= 1; draw_status(); }
#endif
#else
        if (item == 0) cut_selection();
        if (item == 1) copy_selection();
        if (item == 2) paste();
        if (item == 3) set_selection(0, doclen);
        if (item == 4) find_dialog();
        if (item == 5) find_next();
#endif
        break;
    case 2:
#ifdef REU
        if (item == 4) { apply_style(0x80); break; }
        if (item == 5) { apply_style(0x20); break; }
        if (item == 6) { cycle_theme(); break; }
        if (item == 7) { set_small(!small_font); break; }
        if (item == 8) { fixed_on ^= 1; set_small(small_font); break; }
#endif
        apply_style(item ? (unsigned char)(1 << (item - 1)) : 0);
        break;
    case M_COLOR:
        apply_style((unsigned char)(0x40 | item));
        break;
#ifdef REU
    case M_ALIGN:
        set_align(item);
        break;
#endif
    case M_PRINT:
#ifdef CMDMODE
        if (item == 3) { ovl_load(7); print_flush(); break; }     /* (it lives in overlay 7) */
#endif
        print_run(item);
        break;
    case M_HELP:
#ifdef HUN
        if (item == 1) { hun_toggle(); break; }
        if (item == 2) { sound_on ^= 1; key_click(); break; }
#ifdef REU
        if (item == 3) break;                   /* Menu (on / off) : csak a RUN/STOP billentyu tanitasa */
#else
        if (item == 3) { overwrite ^= 1; draw_status(); break; }
        if (item == 4) break;
#endif
#elif defined(REU)
        if (item == 1) { sound_on ^= 1; key_click(); break; }
        if (item == 2) break;
#endif
#ifdef REU
        about();
#else
        message(S_ABOUT, S_ABOUT1, S_ABOUT3, 0);
#endif
        break;
    }
}

/* ------------------------------------------------------------------ */
/* Clavier et souris dans le texte                                     */

static unsigned pos_at(unsigned i, unsigned x)
{
    unsigned p = lstart[i], end = lstart[i + 1], px = 0, q;
    unsigned char w, st = lstyle[i], c;
#ifdef REU
    line_geom(i);
    px = ln_off;
#endif
    gp_reset();
    if (i + 1 >= nlines) end = doclen;
    while (p < end) {
        c = text[p];
        if (IS_MARK(c)) { st = STATE(c); ++p; continue; }
        if (c == CR) break;
        w = CW(c, st);
        q = gp_adv(px, c, st);
        if (q + w / 2 >= x) break;
        px = q + w;
#ifdef REU
        if (c == ' ') px += ln_add();
#endif
        ++p;
    }
    if (p == end && end < doclen && p > lstart[i] && text[p - 1] == ' ') --p;
    return canonical(p);
}

#ifdef REU
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
#endif
static unsigned pos_at_mouse_(void)
{
    unsigned i = top + (mouse_y / 8 >= TEXT_ROW0 ? mouse_y / 8 - TEXT_ROW0 : 0);
#ifdef REU
    if (mouse_y / 8 < TEXT_ROW0 && held && top) i = top - 1;     /* au-dessus du texte : defile vers le haut */
#endif
    if (i >= nlines) i = nlines - 1;
    return pos_at(i, mouse_x >= TEXT_X0 ? mouse_x - TEXT_X0 : 0);
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static unsigned pos_at_mouse(void) { ovl_load(8); return pos_at_mouse_(); }
#else
#define pos_at_mouse pos_at_mouse_
#endif

static void move_vertical(int d)
{
    unsigned i = line_of(cursor), x = cursor_x();
    if (d < 0 && i == 0) return;
    if (d > 0 && i + 1 >= nlines) return;
    cursor = pos_at(i + d, x);
}

static void move_right(void)
{
    unsigned p = cursor;
    while (p < doclen && IS_MARK(text[p])) ++p;
    if (p < doclen) ++p;
    cursor = canonical(p);                          /* a bekezdes elejen az igazitas-jel utan allunk meg */
}

static void move_left(void)
{
    unsigned p;
    if (!cursor) return;
    p = canonical(cursor - 1);
    if (p == cursor && cursor > 1) p = canonical(cursor - 2);   /* az igazitas-jel mogott : az elozo bekezdes vegere */
    cursor = p;
}

/* Accents sous C=. Edition hongroise : les positions de AltGr dans hu_prog
   (q=ő w=ű e=é y=ü u=ú i=í o=ó p=ö a=á), sinon le clavier français. */
#ifdef KBD_HU
/* Le KERNAL ne sait pas faire Shift + C= : avec les deux touches, sa table
   ne rend rien du tout. Plume lit donc la matrice lui-meme tant que C= est
   enfoncee. Deux octets par touche : ce qu'il faut ecrire dans $DC00 pour ne garder
   que sa rangee, puis son masque de colonne. L'ordre fixe le numero rendu par
   hu_key, d'ou la table des lettres juste apres. */
static const unsigned char hu_keys[] = {
    0xFD, 0x40,     /* e */
    0xFD, 0x02,     /* w */
    0xEF, 0x02,     /* i */
    0xEF, 0x40,     /* o */
    0xDF, 0x02,     /* p */
    0x7F, 0x40,     /* q */
    0xF7, 0x40,     /* u */
    0xF7, 0x02,     /* y */
    0xFD, 0x04,     /* a */
    0xDF, 0x08      /* - (donne _) */
};
#define HU_KEYS (sizeof hu_keys / 2)

/* Numeros de hu_key (0xE0 + numero, puis + HU_KEYS si Shift), puis les lettres
   de la police. Aucun de ces codes ne tombe sur ceux que handle_key lit avant
   translate, ni sur les lettres de la police, dont 0x85-0x8C sont aussi les
   touches de fonction (0x8B = couper, 0x85 = enregistrer...). */
static const unsigned char hu_font[] = {
    132, 178, 170, 172, 139, 176, 174, 142, 168, '_',   /* e u i o o o u u a _ */
    146, 179, 171, 173, 180, 177, 175, 155, 169, '_'    /* E U I O O O U U A _ */
};

static unsigned char hu_last = 0xFF;    /* offset deja vu ; 0xFF = C= relachee */
static unsigned char hu_t, hu_rep;      /* a kurzorbillentyuk ismetlese */

/* Touche de la couche C= enfoncee, sous forme 0xE0 + son numero (+ HU_KEYS si Shift),
   ou 0 si C= est relachee ou si la touche a deja ete comptee. $028D dirait
   l'etat de C=, mais le KERNAL le remet a zero pendant sa propre scrutation :
   on lit la matrice (rangee 7, bit 5). */
static unsigned char hu_scan;           /* az utolso vizsgalat idopontja ($A2) */
#ifdef CMDMODE
static unsigned char hu_key(void) { return 0; }                 /* parancs-mod : a szerkesztest a Upic vegzi */
#else
static unsigned char hu_key(void)
{
    unsigned char i, c, d, shift;
    c = PEEK(0xA2);
    if (c == hu_scan) return 0;
    /* once per jiffy: writing $DC00 also flips the POT port select (1351 jitter) */
    hu_scan = c;
    asm("sei");
    POKE(0xDC00, 0x7F);                 /* rangee 7 : C=, et q */
    if (PEEK(0xDC01) & 0x20) {          /* C= relachee */
        if (hu_last >= 0xF4 && hu_last < 0xFE) {        /* kurzor-kijeloles utan : amig a kurzorbillentyu lenn van, a KERNAL kodjait eldobjuk (0xFD) */
            POKE(0xDC00, 0xFE);
            c = PEEK(0xDC01);
            POKE(0xDC00, 0x7F);
            asm("cli");
            hu_last = (c & 0x84) != 0x84 ? 0xFD : 0xFF;
            return 0;
        }
        asm("cli");
        hu_last = 0xFF;
        return 0;
    }
#ifdef HUN
    if (!hun_on && !(PEEK(0xDC01) & 0x10)) {       /* C= + espace : change de clavier */
        POKE(0xDC00, 0x7F);
        asm("cli");
        return 0xFA;
    }
#endif
    POKE(0xDC00, 0xFD);                 /* rangee 1 : Shift gauche, bit 7 */
    c = ~PEEK(0xDC01);
    POKE(0xDC00, 0xBF);                 /* rangee 6 : Shift droit, bit 4 */
    d = ~PEEK(0xDC01);
    shift = ((c & 0x80) | (d & 0x10)) ? HU_KEYS : 0;
#ifdef HUN
    for (i = 0; i < (hun_on ? 0 : 2 * HU_KEYS); i += 2) {       /* magyar kiosztasban a C= betuk nem a hu_key-e */
#else
    for (i = 0; i < 2 * HU_KEYS; i += 2) {
#endif
        POKE(0xDC00, hu_keys[i]);
        if (!(~PEEK(0xDC01) & hu_keys[i + 1])) continue;
        POKE(0xDC00, 0x7F);
        asm("cli");
        if (i == hu_last) return 0;
        hu_last = i;
        return 0xE0 + (i >> 1) + shift;
    }
    POKE(0xDC00, 0xFE);                 /* 0. sor : a kurzorbillentyuk (a C= + kurzor kijelol) */
    c = ~PEEK(0xDC01);
    POKE(0xDC00, 0x7F);
    asm("cli");
    if (c & 0x84) {
        i = (c & 0x80) ? 0xF6 : 0xF4;               /* le, jobbra ; Shiftel fel, balra */
        if (shift) ++i;
        if (i == hu_last) {
            if ((unsigned char)(PEEK(0xA2) - hu_t) < hu_rep) return 0;
            hu_rep = 5;
        } else {
            hu_last = i;
            hu_rep = 25;
        }
        hu_t = PEEK(0xA2);
        return i;
    }
    hu_last = hun_on ? 0xFF : 0xFE;     /* C= tenue, aucune touche de la couche (magyar kiosztasban a KERNAL billentyuit nem dobjuk el) */
    return 0;
}
#endif
#else
static const unsigned char cbm_keys[]   = { 0xB1, 0xB2, 0xA3, 0xB0, 0xAB, 0xBC, 0xB8, 0xB7, 0xB9, 0xA2, 0xA1, 0xB6, 0xAF };
static const unsigned char cbm_accent[] = { 132,  133,  134,  128,  129,  131,  140,  141,  138,  136,  137,  135,  156 };
#endif
static const unsigned char col_keys[8] = { 0x90, 0x05, 0x1C, 0x9F, 0x9C, 0x1E, 0x1F, 0x9E };   /* CTRL + 1 ... 8 : a KERNAL szinkodjai (fekete = alapszin, feher, piros, cian, lila, zold, kek, sarga) */
static const unsigned char ctrl_pun[8] = { 0x81, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9A, 0x9B };   /* C= + 1 ... 8 */
static unsigned char translate(unsigned char k)
{
    unsigned char j;
#ifndef KBD_HU
    unsigned char i;
#endif
    for (j = 0; j < 8; ++j) if (k == ctrl_pun[j]) return 182 + j;           /* „ ” “ ‘ ’ – — • */
#ifdef KBD_HU
    /* Lettres rendues par hu_key (voir hu_font). */
    if (k >= 0xE0 && k < 0xE0 + 2 * HU_KEYS) return hu_font[k - 0xE0];
#endif
#ifdef KBD_DK
    /* Clavier danois : : ; @ donnent æ ø å, Shift les majuscules ;
       Shift + . et Shift + , donnent : et ; ; C= + @ donne @. */
    switch (k) {
    case 0x3A: return 162;
    case 0x3B: return 163;
    case 0x40: return 164;
    case 0x5B: return 165;
    case 0x5D: return 166;
    case 0xBA: return 167;
    case 0x3E: return ':';
    case 0x3C: return ';';
    case 0xA4: return '@';
    }
#endif
    if (k >= 0x41 && k <= 0x5A) return k + 0x20;
    if (k >= 0xC1 && k <= 0xDA) return k - 0x80;
    if (k >= 0x20 && k <= 0x40) return k;
    if (k == 0x5B || k == 0x5D) return k;
    if (k == 0x5C) return 161;
    if (k == 0xDC) return '_';              /* C= + - : tiret bas */
    if (k == 0x5E) return '^';
#ifdef HUN
    if (k == 0x5F) return 181;              /* C= + <- : fleche gauche du C64 */
#endif
    if (k == 0xA0) return ' ';
#ifndef KBD_HU
    for (i = 0; i < sizeof cbm_keys; ++i) if (k == cbm_keys[i]) return cbm_accent[i];
#endif
    return 0;
}

/* Apres un deplacement, le style de frappe suit le texte. */
static void cursor_moved(void)
{
    unsigned p = cursor;
    while (p < doclen && IS_MARK(text[p])) ++p;   /* a jelzo a kurzor alatti betu stilusat mutatja */
    style = style_before(p);
    place_cursor();
    draw_status();
}

/* Billentyuklik : un clic de bruit (voix 1). L'enveloppe (attaque 0, decroissance
   courte, tenue 0) s'eteint toute seule. */
#define CLICK_NOISE_FREQ  0x58          /* octet haut de la frequence du bruit */
#define CLICK_NOISE_DECAY 0x00          /* 0 = 6 ms, 1 = 24 ms, 2 = 48 ms */
#define CLICK_VOLUME      15

static void key_click(void)
{
    if (!sound_on) return;
    POKE(0xD418, CLICK_VOLUME);
    POKE(0xD401, CLICK_NOISE_FREQ);
    POKE(0xD405, CLICK_NOISE_DECAY);
    POKE(0xD406, 0);
    POKE(0xD404, 0x80);                 /* porte fermee puis ouverte : rearme l'enveloppe */
    POKE(0xD404, 0x81);                 /* bruit */
}

#ifdef REU
/* CLR/HOME : debut de la ligne ; deja au debut : fin de la ligne. */
#ifdef REU
#pragma code-name (push, "OVERLAY15")
#pragma rodata-name (push, "OVERLAY15")
#endif
static void home_end_(void)
{
    unsigned i = line_of(cursor), e;
    if (cursor != lstart[i]) { cursor = lstart[i]; return; }
    e = lstart[i + 1];
    if (i + 1 < nlines && e > lstart[i]) --e;
    cursor = canonical(e);
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void home_end(void) { ovl_load(15); home_end_(); }
#else
#define home_end home_end_
#endif

/* Suppression vers l'avant (Shift + CLR/HOME). */
static void delete_after(void)
{
    unsigned p = cursor;
    if (has_selection()) { delete_selection(); return; }
    anchor = NOSEL;
    while (p < doclen && IS_MARK(text[p])) ++p;
    if (p < doclen) delete_range(cursor, canonical(p + 1));     /* a CR utan az igazitas-jel is torlodik */
}
#endif
#ifdef HUN
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
/* C= et espace tenues ensemble ? */
static unsigned char cs_down(void)
{
    unsigned char r;
    asm("sei");
    POKE(0xDC00, 0x7F);
    r = PEEK(0xDC01);
    POKE(0xDC00, 0x7F);
    asm("cli");
    return !(r & 0x10) || !(r & 0x20);
}

static void hun_toggle_(void)
{
    hun_on ^= 1;
    hun_set(hun_on);
    draw_status();
    while (cs_down()) poll_mouse();             /* attend le relachement : pas de double bascule */
    POKE(198, 0);                               /* ni de repetition de l'espace */
    joy_hold = 3;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void hun_toggle(void) { ovl_load(8); hun_toggle_(); }
#endif

/* C= + kurzor : kijeloles a kurzor mozgatasaval (a 9. overlayben). */
#ifdef REU
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
#endif
static void selmove_(unsigned char k)
{
    unsigned oc = cursor, nc, a;
    unsigned char ext = (anchor == NOSEL && (k == 0xF5 || k == 0xF7) && oc < doclen);     /* visszafele indulva a kurzor alatti karakter is a kijelolesbe esik */
#ifdef REU
    unsigned wb = (unsigned)win_base;       /* a mozgatas az ablakot is csusztathatja (az anchor-t az anchor_fix kovetia) */
#endif
    if (k == 0xF4 || k == 0x1D) move_right();
    else if (k == 0xF5 || k == 0x9D) move_left();
    else move_vertical(k == 0xF6 || k == 0x11 ? 1 : -1);
    /* a regi kijeloles hatarai a regi kurzorral szamolodnak (az ujrarajzolashoz) */
    nc = cursor;
#ifdef REU
    oc -= (unsigned)win_base - wb;
#endif
    cursor = oc;
    a = anchor;
    if (a == NOSEL) a = oc + ext;
    else if (oc >= a) { if (nc < a && a < doclen) ++a; }        /* a kiindulo karakter az iranyvaltasnal is a kijelolesben marad */
    else if (nc >= a) --a;
    set_selection(a, nc);
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void selmove(unsigned char k) { ovl_load(8); selmove_(k); }
#else
#define selmove selmove_
#endif

#ifdef CMDMODE
static void handle_key(unsigned char k) { (void)k; }                 /* parancs-mod : a szerkesztest a Upic vegzi */
#else
static void handle_key(unsigned char k)
{
    unsigned char c;
#ifdef KBD_HU
    if (k >= 0xF4 && k <= 0xF7) { selmove(k); cursor_moved(); return; }
#else
    if ((PEEK(0x028D) & 2) && (k == 0x1D || k == 0x9D || k == 0x11 || k == 0x91)) { selmove(k); cursor_moved(); return; }       /* C= tartva */
#endif
#ifdef REU
    if ((k < 0x11 && k != 9 && k != 13 && k != 5) || k == 0x13 || k == 0x16 || k == 0x18 || (k >= 0x89 && k <= 0x8C)) {
        c = quick_key(k);                               /* az overlay csak donti (menu * 8 + pont + 1) : a menupontot a rezidens kod hivja (az betolthet overlayt) */
        if (c) { do_menu((unsigned char)((c - 1) >> 3), (unsigned char)((c - 1) & 7)); return; }
    }
#endif
    switch (k) {
    case CR:   key_click(); insert_char(CR); return;
    case 0x14: key_click(); delete_before(); return;
    case 0x1D: clear_selection(); move_right(); break;
    case 0x9D: clear_selection(); move_left(); break;
    case 0x11: clear_selection(); move_vertical(1); break;
    case 0x91: clear_selection(); move_vertical(-1); break;
#ifdef REU
    case 0x13: clear_selection(); home_end(); break;
    case 0x09: { unsigned char i; key_click(); for (i = 0; i < 4; ++i) insert_char(' '); return; }
    case 0x94: key_click(); delete_after(); return;     /* Shift + CLR/HOME ou Shift + INST/DEL : suppression vers l'avant (le KERNAL repete 0x94 comme 0x14) */
#else
    case 0x13: clear_selection(); cursor = lstart[line_of(cursor)]; break;
#endif
#ifdef HUN
    case 0xFA: hun_toggle(); return;
    case 0xFB: overwrite ^= 1; draw_status(); return;
#endif
    case 3:    kbd_menu(0); return;                            /* a kijeloles megmarad : a menubol vagas / masolas / beillesztes */
    case 0x85:
#ifdef REU
        f1_save();
#else
        save_doc();
#endif
        return;
    case 0x86: apply_style(BOLD); return;
    case 0x87: apply_style(ITALIC); return;
    case 0x88: apply_style(UNDERLINE); return;
    case 0x89: copy_selection(); return;
    case 0x8A: paste(); return;
    case 0x8B: cut_selection(); return;
    case 0x8C: find_next(); return;
    case 0x06: cycle_theme(); return;                  /* CTRL + fleche gauche (en HUN la touche du zero) : couleurs */
#ifdef REU
    case 0x1A: undo(); break;
    case 0x19: redo(); break;                           /* CTRL+Z, RESTORE : annuler */
#endif
    case 0x12: apply_style(0x80); return;               /* CTRL+9 : RVS ON (inverz) */
    case 0x92: apply_style(0x20); return;               /* CTRL+0 : RVS OFF */
#ifdef REUTEST
    case 0x8D: print_run(1); return;
    case 0xA0: load_named(); redraw_all(); return;        /* le nom est dans filename (outil de test) */
#ifdef RTF
    case 0x9E: rtf_open(); redraw_all(); return;          /* le nom est dans filename (outil de test) */
    case 0x9F: strcpy(rtfname, "\x4F\x55\x54"); rtf_write(rtfname); return;       /* OUT */
#endif
    case 0x8E: {                         /* impression de test vers une somme */
        pr_sink = 1; pr_sum = pr_cnt = 0; print_ok = 1;
        print_begin(); print_text(0); print_end();
        *(unsigned *)0x02B4 = 0xA55A;    /* fini */
        pr_sink = 0; return; }
    case 0x90: { unsigned char i; clear_selection(); for (i = 0; i < 100; ++i) move_vertical(1); break; }
    case 0x05: { unsigned char i; clear_selection(); for (i = 0; i < 100; ++i) move_vertical(-1); break; }
#endif
    default:
        for (c = 0; c < 8; ++c) if (k == col_keys[c]) { apply_style(0x40 | c); return; }
        c = translate(k);
        if (c) { key_click(); insert_char(c); }
        return;
    }
    cursor_moved();
}
#endif

#ifdef REU
/* Clic ou glissement dans l'ascenseur : la fenetre va a cet endroit du document. */
/* La fenetre va a la position y (0..SBAR_H-16) de l'ascenseur. */
#pragma code-name (push, "OVERLAY8")
#pragma rodata-name (push, "OVERLAY8")
static void sbar_end_(void)                     /* a csuszka legalja : a dokumentum vege */
{
    unsigned L, n;
        for (n = 0;;) {
            L = doclen;
            while (L && (text[L - 1] == CR || text[L - 1] == ' ')) --L;     /* az utolso szoveges karakter utan */
            if ((L && nlines >= VISIBLE + 8) || !win_base || ++n > 16) break;
            slide_back();
        }
        top = nlines > VISIBLE ? nlines - VISIBLE : 0;   /* az utolso teljes oldal, a kurzor a dokumentum vegen (az also sorban) */
        cursor = doclen;
        if (L && nlines > VISIBLE) {
            n = line_of(L - 1) + 1;             /* sorok az utolso szoveges sorig */
            if (nlines - n >= VISIBLE) {        /* tobb ures sor a vegen, mint a kepernyo : feljebb, az utolso szoveges sor az also 5. */
                top = n + 4 > VISIBLE ? n + 4 - VISIBLE : 0;
                cursor = L;
            }
        }
    draw_text_area();
    place_cursor();
    cursor_moved();
}

static void sbar_goto_(unsigned y)
{
    unsigned L;
    dpos R, g;
    if (SBAR_LINES) {
        R = nlines > VISIBLE ? nlines - VISIBLE : 0;
        L = (unsigned)(R * y / (SBAR_H - 16));
        clear_selection();
    } else {
        R = sbar_range();
        g = y == SBAR_H - 16 ? win_base + doclen + suf_len : R * y / (SBAR_H - 16);     /* legalul : a dokumentum vege (nem becsult) */
        goto_global(g, g);
        anchor = NOSEL;
        L = line_of((unsigned)(g - win_base));
    }
    cursor = lstart[L];
    top = L;
    maybe_slide();                              /* la fenetre peut glisser : d'abord elle, puis l'ecran */
    if (y == SBAR_H - 16 && !suf_len) { sbar_end_(); return; }   /* legalul : a nezetet az sbar_end_ allitja be es rajzolja ki */
    if (!suf_len && nlines > VISIBLE && top + VISIBLE > nlines) {      /* fin du document : derniere page pleine */
        top = nlines - VISIBLE;
        cursor = lstart[top];
    }
    draw_text_area();
    place_cursor();
    cursor_moved();
}

#pragma rodata-name (pop)
#pragma code-name (pop)
static void sbar_goto(unsigned y) { ovl_load(8); sbar_goto_(y); }

/* Clic ou glissement : le curseur suit la souris tout de suite, le texte
   suit quand la souris s'arrete un instant (6 images) et au relachement. */
/* Un oldal : le curseur et l'ecran avancent (ou reculent) de VISIBLE - 1 lignes, en deux temps pour
   que la fenetre ait le temps de glisser. */
#pragma code-name (push, "OVERLAY12")
#pragma rodata-name (push, "OVERLAY12")
static void page_step_(unsigned char down)
{
    unsigned char part, guard;
    unsigned i, ni, n, x;
    clear_selection();
    for (part = 0; part < 3; ++part) {          /* trois fois (VISIBLE - 1) / 3 lignes : la fenetre glisse entre-temps */
        n = (VISIBLE - 1) / 3;
        for (guard = 0; !down && guard < 12; ++guard) {   /* vers le haut : assez de lignes avant le curseur (un paragraphe par glissement) */
            i = line_of(cursor);
            if (i >= n + 6 || !win_base) break;
            slide_back();
        }
        i = line_of(cursor);
        x = cursor_x();
        if (down) {
            ni = i + n < nlines ? i + n : nlines - 1;
            top += ni - i;
        } else {
            ni = i > n ? i - n : 0;
            n = i - ni;
            top = top > n ? top - n : 0;
        }
        cursor = pos_at(ni, x);
        maybe_slide();
    }
    if (!suf_len && top + VISIBLE > nlines) top = nlines > VISIBLE ? nlines - VISIBLE : 0;
    draw_text_area();
    cursor_moved();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void page_step(unsigned char down) { ovl_load(12); page_step_(down); }

/* A gorgetosav csuszkaja lenyomva fekete (a kek temaban sotetkek, mert ott alapbol fekete). */
#ifdef REU
#pragma code-name (push, "OVERLAY11")
#pragma rodata-name (push, "OVERLAY11")
#endif
static void sb_ink_(unsigned char pressed)
{
    unsigned char r, d = dark_tone[theme_no];
    if (pressed) d = d ? 0 : COLOR_BLUE;
    for (r = TEXT_ROW0; r < FOOT_ROW; ++r) color_cells(r, 39, 1, (unsigned char)((d << 4) | (COL_BAR & 15)));
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void sb_ink(unsigned char pressed) { ovl_load(11); sb_ink_(pressed); }
#else
#define sb_ink sb_ink_
#endif

#ifdef CMDMODE
static void sbar_drag(void) {}                 /* parancs-mod : a szerkesztest a Upic vegzi */
#else
static void sbar_drag(void)
{
    unsigned yy = mouse_y > TEXT_ROW0 * 8 ? mouse_y - TEXT_ROW0 * 8 : 0, ty = sbar_ty(), y, shown = 0xFFFF;
    unsigned char off = (unsigned char)(yy - ty), since = PEEK(0xA2), todo = 0, first = 1, down;
    sb_ink(1);
    if (yy < ty || yy >= ty + 16) {             /* clic au-dessus / au-dessous du curseur : page par page */
        down = yy >= ty;
        do {
            page_step(down);
            since = PEEK(0xA2);
            do poll_mouse(); while (held && (unsigned char)(PEEK(0xA2) - since) < (first ? 25 : 7));
            first = 0;
            yy = mouse_y > TEXT_ROW0 * 8 ? mouse_y - TEXT_ROW0 * 8 : 0;
            ty = sbar_ty();
            if (down ? ty + 16 > yy : yy >= ty) break;     /* le curseur a rejoint la souris */
        } while (held);
        sb_ink(0);
        return;
    }
    do {
        yy = mouse_y > TEXT_ROW0 * 8 ? mouse_y - TEXT_ROW0 * 8 : 0;
        y = yy > off ? yy - off : 0;
        if (y > SBAR_H - 16) y = SBAR_H - 16;
        if (y != shown) { shown = y; since = PEEK(0xA2); todo = 1; draw_thumb(y); }
        else if (todo && (unsigned char)(PEEK(0xA2) - since) >= 6) { todo = 0; sbar_goto(y); }
        poll_mouse();
    } while (held);
    sb_ink(0);
    if (todo) sbar_goto(y);
}
#endif
#endif

#ifdef REU
/* Double clic : le mot sous le pointeur ; triple clic : la phrase (jusqu'a . ! ? ou fin de paragraphe). */
#pragma code-name (push, "OVERLAY3")
#pragma rodata-name (push, "OVERLAY3")
static unsigned char wordch(unsigned char c)
{
    return (c >= '0' && c <= '9') || ((c | 32) >= 'a' && (c | 32) <= 'z') || (c >= 128 && c < 182);
}

static unsigned char endch(unsigned char c)
{
    return c == '.' || c == '!' || c == '?';
}

static void select_unit_(unsigned p, unsigned char n)
{
    unsigned a = p, b = p;
    unsigned char c;
    if (n == 2) {
        while (a && wordch(text[a - 1])) --a;
        while (b < doclen && wordch(text[b])) ++b;
    } else {
        while (a) {
            c = text[a - 1];
            if (c == CR || (c == ' ' && a > 1 && endch(text[a - 2]))) break;
            --a;
        }
        while (b < doclen && (c = text[b]) != CR) { ++b; if (endch(c)) break; }
    }
    if (a == b) return;
    set_selection(a, b);
    cursor_moved();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void select_unit(unsigned p, unsigned char n) { ovl_load(3); select_unit_(p, n); }
#endif

static void kbd_menu(unsigned char m)
{
    menu_kb = 1;
    mouse_x = menu_x[m];
    mouse_y = 0;
    handle_click();
}

#ifdef CMDMODE
static void handle_click(void) {}                 /* parancs-mod : a szerkesztest a Upic vegzi */
#else
static void handle_click(void)
{
    unsigned char row = mouse_y / 8, m, k;
    unsigned p;
    if (row == 0) {
        for (m = 0; m < NMENUS; ++m) {
            if (mouse_x >= menu_x[m] && mouse_x < menu_x[m + 1]) {
                menu_go(m);
                if (menu_next) { m = menu_next - 1; menu_next = 0; kbd_menu(m); }
                return;
            }
        }
        return;
    }
    if (row == 1) {
#ifdef REU
        for (k = 0; k < 7; ++k) {
            if (mouse_x >= AL_X + k * 18 && mouse_x < AL_X + k * 18 + 16) { if (k < 4) set_align(k); else apply_style((unsigned char)(1 << (k - 4))); }
        }
#else
        for (k = 0; k < 3; ++k) {
            if (mouse_x >= STYLE_X + k * 18 && mouse_x < STYLE_X + k * 18 + 16) apply_style((unsigned char)(1 << k));
        }
#endif
        return;
    }
#ifdef REU
    if (reu_on && mouse_x >= SBAR_X && row < FOOT_ROW) { sbar_drag(); return; }
#endif
    p = pos_at_mouse();
    if (extend) {
        set_selection(anchor == NOSEL ? cursor : anchor, p);
        return;
    }
#ifdef REU
    if (click_hold && p == click_p && click_n < 3) ++click_n; else click_n = 1;
    click_p = p;
    if (click_n > 1) {
        select_unit(p, click_n);
        while (held) poll_mouse();
        click_hold = 20;
        return;
    }
#endif
    if (anchor != NOSEL) set_selection(NOSEL, p);
    else cursor = p;
    cursor_moved();
    anchor = p;
#ifdef REU
    agl = win_base + p;
#endif
    while (held) {
        poll_mouse();
        p = pos_at_mouse();
        if (p != cursor) set_selection(anchor, p);
#ifdef REU
        maybe_slide();
#endif
    }
    if (anchor == cursor) anchor = NOSEL;
#ifdef REU
    click_hold = 20;
#endif
}
#endif

/* ------------------------------------------------------------------ */
/* Sprites : fleche (sprite 0) et curseur texte (sprites 1 et 2)       */

static const unsigned char arrow[] = {
    0x80, 0xC0, 0xE0, 0xF0, 0xF8, 0xFC, 0xFE, 0xF8, 0xD8, 0x8C, 0x0C, 0x06, 0x06
};

#ifdef REU
static const unsigned char hourglass[] = {
    0x80, 0xFF, 0xFF, 0x7E, 0x3C, 0x18, 0x18, 0x3C, 0x7E, 0xFF, 0xFF, 0, 0
};

static void disk_busy(unsigned char on)
{
    unsigned char i, *spr = (unsigned char *)0xC000;
    if (sd_on || sd_pk)                         /* az UCI-hoz nem kell elrejteni a spritot : csak a nyil valt */
        for (i = 0; i < sizeof arrow; ++i) spr[i * 3] = on ? hourglass[i] : arrow[i];
    else POKE(0xD015, on ? 0 : 1);
}

#endif

#ifdef REU
#pragma code-name (push, "OVERLAY11")
#pragma rodata-name (push, "OVERLAY11")
#endif
static void sprites_init_(void)
{
    unsigned char i, *spr = (unsigned char *)0xC000;
    memset(spr, 0, 128);
    for (i = 0; i < sizeof arrow; ++i) spr[i * 3] = arrow[i];
    memset(CUR_BLOCK, 0, 64);
    *(unsigned char *)0xCFF8 = 0;
    *(unsigned char *)0xCFF9 = 1;
    *(unsigned char *)0xCFFA = 47;              /* $CBC0, libre apres lstyle */
    VIC.spr_ena = 0x01;
    /* A cc65 egerdriver a pointer 232. pixele alatt "and #$00"-val torli a $D010 osszes bitjet (a text-kurzor sprite-jainak 8. bitjet is) : #$FE-re javitom */
    for (spr = (unsigned char *)0x0800; spr[0] != 0x8A || spr[1] != 0x69 || spr[2] || spr[3] != 0xD0 || spr[5] != 0xAD || spr[8] != 0x29; ++spr)
        if (spr >= (unsigned char *)0xBF00) return;
    spr[9] = 0xFE;
}
#ifdef REU
#pragma rodata-name (pop)
#pragma code-name (pop)
static void sprites_init(void) { ovl_load(11); sprites_init_(); }
#else
#define sprites_init sprites_init_
#endif


#ifdef CMDMODE
/* ------------------------------------------------------------------ */
/* Parancs-mod : a Upic-motor (tools/upic) a fajl- es nyomtatasi menupontokat ezzel a programmal (a klasszikus PlumE) vegezteti, amely
   a RAM-kepeben az REU 2. bankjaban marad a hivasok kozott (a fajlnev, az SD-ut, a legutobbi fajlok, a formatum itt el).
   A dokumentum kozos : ugyanaz a REU-modell (prefix / ablak / szuffix, naplo), csak az allapotvaltozok es az ablak utaznak
   a levelben (REU 3. bank, nyers cim) : +0 a rekord (struct cmdrec), +0x1000 az ablak szovege.
   A kepernyon egy allapotkep, a parbeszedablakok a 26d-beliek. */
#define MB_A      0x030000UL
#define MB_DOC    0x031000UL
extern void cmd_save_sp(void), cmd_leave(void), cmd_kinit(void), cmd_reenter(void);
static struct cmdrec {
    unsigned char m, item, flags, banks;        /* menu, menupont ; ki : 1 uj dokumentum (a naplo uj), 2 a cim / dirty valtozott */
    unsigned long win_base, suf_len, jr_len, jr_last, jb, rl, jr_lp;
    unsigned doclen, cursor, jr_n, redo_n, jr_ld, jr_li;
    unsigned char dirty, jr_ok, jr_lf, theme;
    unsigned umax;                              /* a Upic ablakanak felso hatara */
    char title[28];                             /* a cimsorba (szoveg-kodok) */
} cr;
static void mb_raw(unsigned char fetch, void *mem, dpos ra, unsigned n)
{
    reu_base = 0;
    reu_move(fetch, mem, ra, n);
    reu_base = 4;
}
/* the status picture : the theme's colours, the header, a panel ; the dialogs come over it (fix71 : OVERLAY20 ; an autosave : a
   blue picture with "Autosave..." in the C64's own letters, as the Upic's 50 Hz message, instead of the status picture) */
#pragma code-name (push, "OVERLAY20")
#pragma rodata-name (push, "OVERLAY20")
static const char st_file[] = "File", st_print[] = "Print", st_work[] = "Working", st_plum[] = "Plum", st_e[] = "E",
    st_ver[] = "PlumE 26f-U", st_svc[] = "file and printer services";
static const unsigned char au_t[] = { 65, 21, 20, 15, 19, 1, 22, 5, 46, 46, 46 };    /* "Autosave..." : screen codes, lower case set */
static void cmd_open_(void)
{
    unsigned char r, k, o;
    mb_raw(1, &o, 0x0100F6UL, 1);              /* the Upic's zr_jb (its RAM in REU bank 1) : $40 an autosave */
    if (o & 0x40) {
        unsigned char *b = (unsigned char *)(0xE000 + 12 * 320 + 14 * 8);
        const unsigned char *g;
        sprites_init();
        mouse_hide();
        POKE(0xD011, 0x2B);                     /* (display off while it is made : no old picture) */
        POKE(0xD020, 11);                       /* the Upic's frame colour all over */
        memset((void *)0xE000, 0, 8000);
        memset((void *)0xCC00, 0xFB, 1000);     /* light grey on dark grey */
        o = PEEK(1);
        __asm__("php");
        __asm__("sei");
        POKE(1, o & 0xFB);                      /* the character ROM at $D800 (lower case set) */
        for (r = 0; r < sizeof au_t; ++r) {
            g = (const unsigned char *)0xD800 + au_t[r] * 8;
            for (k = 0; k < 8; ++k) b[k] = g[k];
            b += 8;
        }
        POKE(1, o);
        __asm__("plp");
        POKE(0xDD02, PEEK(0xDD02) | 3);         /* VIC bank 3, screen $CC00, bitmap $E000 (as gfx_init) */
        POKE(0xDD00, PEEK(0xDD00) & 0xFC);
        POKE(0xD018, 0x38);
        POKE(0xD016, 0xC8);
        POKE(0xD011, 0x3B);
        return;
    }
    gfx_init();
    set_theme();
    clear_cells(0, 0, 320);
    page_colors(1);
    for (r = 2; r < FOOT_ROW; ++r) color_cells(r, 0, 40, COL_PAGE);
    put_text(8, 0, cr.m == 0 ? st_file : cr.m == 5 ? st_print : st_work, BOLD);
    put_text(304 - text_width(st_plum, BOLD), 0, st_plum, BOLD);
    put_text(304, 0, st_e, BOLD);
    panel(18, 4, 40, 240);
    put_text(56, 19, st_ver, BOLD);
    put_text(56, 20, st_svc, 0);
    sprites_init();                             /* a KERNAL-inditas a sprite-okat is torolte */
    mouse_hide();
    mouse_show();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY19")
#pragma rodata-name (push, "OVERLAY19")
static void cmd_export_(void)
{
    unsigned n;
    char *t = cr.title;
    if (doclen > cr.umax) {                     /* a Upic ablaka kisebb : a vege a szuffix ele kerul */
        n = doclen - cr.umax;
        reu_move(0, text + cr.umax, suf_end - suf_len - n, n);
        suf_len += n;
        doclen = cr.umax;
        if (cursor > doclen) cursor = doclen;
    }
    cr.flags = cmd_new | 2 | doc_fmt << 4;      /* (26f-U : the format, for the Upic's menus) */
    cr.dirty = dirty;
    cr.win_base = win_base;
    cr.suf_len = suf_len;
    cr.doclen = doclen;
    cr.cursor = cursor;
    cr.jr_len = jr_len; cr.jr_last = jr_last; cr.jb = jb; cr.rl = rl; cr.jr_lp = jr_lp;
    cr.jr_n = jr_n; cr.redo_n = redo_n; cr.jr_ld = jr_ld; cr.jr_li = jr_li;
    cr.jr_ok = jr_ok; cr.jr_lf = jr_lf;
    if (sd_on && filename[0]) strcpy(t, sd_title);
    else petscii_to_text(t, filename);
    if (!filename[0]) strcpy(t, S_UNTITLED);
    mb_raw(0, &cr, MB_A, sizeof cr);
    { unsigned ra = (unsigned)cmd_reenter; mb_raw(0, &ra, MB_A + 0x106, 2); }     /* a kovetkezo belepes : a stub ezt tolti a $0106-ra */
    if (doclen) mb_raw(0, text, MB_DOC, doclen);
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void cmd_export(void) { ovl_load(19); cmd_export_(); }
static void ii_(unsigned char op);
static void img_ins(void) { unsigned char r; ovl_load(19); ii_(9); r = choose(cr.title, 0); ovl_load(19); ii_(r); lp(2); }
#pragma code-name (push, "OVERLAY9")
#pragma rodata-name (push, "OVERLAY9")
static unsigned char codes_room(void)           /* 26f-U, the codes view : room under the end part for the written size ; rl_mem, rtf_ra there */
{
    rl_mem = suf_end - suf_len - rtf_tot;
    if (rl_mem < win_base + doclen + 8192UL) { rl_mem = 0; rtf_txt = rtxt = 0; message(S_OPENRTF, S_FULL, 0, 0); return 0; }
    rtf_ra = rl_mem;
    SD_SIZE = rtf_tot;
    return 1;
}
#pragma rodata-name (pop)
#pragma code-name (pop)
#pragma code-name (push, "OVERLAY17")
#pragma rodata-name (push, "OVERLAY17")
static void cmd_import_(void)
{
    dirty = cr.dirty;
    win_base = cr.win_base;
    suf_len = cr.suf_len;
    doclen = cr.doclen > MAXDOC ? MAXDOC : cr.doclen;
    if (doclen) mb_raw(1, text, MB_DOC, doclen);
    cursor = cr.cursor > doclen ? doclen : cr.cursor;
    anchor = NOSEL;
    top = 0;
    jr_len = cr.jr_len; jr_last = cr.jr_last; jb = cr.jb; rl = cr.rl; jr_lp = cr.jr_lp;
    jr_n = cr.jr_n; redo_n = cr.redo_n; jr_ld = cr.jr_ld; jr_li = cr.jr_li;
    jr_ok = cr.jr_ok; jr_lf = cr.jr_lf;
    theme_no = cr.theme;
    first_mark = 0;                             /* (legfeljebb : a stilus-kereses az elejerol indul) */
    win_style = sc_ok = win_al_ok = 0;
    lines_before = 0; lines_exact = 0; ix_reset();
    layout_all();
}
#pragma rodata-name (pop)
#pragma code-name (pop)
static void cmd_import(void) { ovl_load(17); cmd_import_(); }      /* (26f-U : in OVERLAY17, the room for the codes view) */
void cmd_run(void)
{
    static dpos wb0, sl0;
    static unsigned dl0;
   
    CMDMARK(7);
    mb_raw(1, &cr, MB_A, sizeof cr);
    cmd_import();
    cmd_new = 0;
    cmd_on = 1;
   
    ovl_load(20);
    cmd_open_();
   
    wb0 = win_base; sl0 = suf_len; dl0 = doclen;
    op_ok = 0;
    if (cr.item < 97) { mb_raw(1, outbuf, 0x0302E0UL, 4); if (memcmp(outbuf, pf_last, 4)) pos_io(1); }    /* 26f-U : a Prefs change (keys too) saved */
    if (cr.m == 0 && cr.item == 0) new_doc();   /* (a Upic mar megkerdezte, ha volt mentetlen valtozas) */
    else if (cr.m == 0 && cr.item == 97) pos_io(1);     /* the picture position saved */
    else if (cr.m == 0 && cr.item == 98) { static const unsigned char ff[4] = { 0xFF, 0xFF, 0xFF, 0xFF }; mb_raw(0, (void *)ff, MB_A + 0x2E0, 4); pos_io(0); }   /* at start : the recent files and the picture position */
    else if (cr.item == 96) img_ins();
    else if (cr.m == 7 && cr.item == 5) { pos_io(1); codes_view(); }        /* 26f-U : Prefs > Show plain text */
    else if (cr.m != 0 || cr.item != 98) { CMDMARK(8); do_menu(cr.m, cr.item); }    /* 98 : only the recent files for the Upic */
    /* a betoltes nem mindig a new_doc-on at megy : a dokumentum valtozasa, vagy sikeres megnyitas / ujratoltes */
    if (win_base != wb0 || suf_len != sl0 || doclen != dl0 || (op_ok && cr.m == 0 && (cr.item == 1 || cr.item == 2 || cr.item == 3 || cr.item >= 100)))
        cmd_new = 1;
    CMDMARK(9);
    rc(0);                                      /* the recent files (count, names) for the Upic's File menu : mailbox +$200 */
    mb_raw(0, outbuf + 339, MB_A + 0x200, 1 + 5 * 28);
    mouse_hide();
    cmd_export();
}
#endif

void main(void)
{
#ifdef CMDMODE
    cmd_kinit();                                        /* a Upic-motor allapota utan a KERNAL / VIC alapallapota */
    mb_raw(1, &cr, MB_A, sizeof cr);                    /* (a REU merete a reu_probe_size elott) */
    cmd_banks = cr.banks;
#endif
    CMDMARK(1);
    POKE(0x0291, 0x80);
    findtext[0] = 0;
#ifdef REU
    reptext[0] = 0;
#endif
#ifdef KBD_HU
    hu_last = 0xFF;                     /* aucune touche de la couche vue */
#endif                            /* tampon cassette : pas remis a zero */
    CMDMARK(2);
    gfx_init();
#ifdef REU
    fsmall = 1;                                 /* alapertelmezett a kis betukeszlet */
    font_load(1);
#endif
    CMDMARK(3);
    sprites_init();
    set_theme();
    mouse_install(&mouse_def_callbacks, mouse_static_stddrv);
    CMDMARK(4);
    mouse_show();
    CMDMARK(0x41);
#ifdef REU
    reu_on = reu_detect();
    CMDMARK(0x42);
    if (reu_on) {
        reu_probe_size();
        CMDMARK(0x43);
        if (suf_end < 0x20000UL) reu_on = 0;        /* il faut au moins 256 Ko */
    }
#endif
    CMDMARK(5);
    new_doc();
#ifdef REUTEST
    {   /* TESTPARAS paragraphes de 45 octets, "pNNNNNN wNN wNN ... " : verifiable sur l'hote */
        dpos dst = suf_end - 45UL * TESTPARAS;
        unsigned long j;
        unsigned k, w;
        unsigned char *b = outbuf;
        for (j = 1; j <= TESTPARAS; ++j) {
            b[0] = 'p';
            w = (unsigned)(j / 1000);
            b[1] = (unsigned char)('0' + w / 100);
            b[2] = (unsigned char)('0' + (w / 10) % 10);
            b[3] = (unsigned char)('0' + w % 10);
            w = (unsigned)(j % 1000);
            b[4] = (unsigned char)('0' + w / 100);
            b[5] = (unsigned char)('0' + (w / 10) % 10);
            b[6] = (unsigned char)('0' + w % 10);
            b[7] = ' ';
            for (k = 0; k < 9; ++k) {
                w = (unsigned)((j * 7 + k * 3) % 100);
                b[8 + k * 4] = 'w';
                b[9 + k * 4] = (unsigned char)('0' + w / 10);
                b[10 + k * 4] = (unsigned char)('0' + w % 10);
                b[11 + k * 4] = ' ';
            }
            b[44] = CR;
            reu_move(0, b, dst, 45);
            dst += 45;
        }
        suf_len = 45UL * TESTPARAS;
        pull_tail();
    }
#endif
#ifdef REUTEST
    dbg_state();
#endif
    redraw_all();
    nmi_off();                                          /* RESTORE ne doit plus relancer le BASIC */
#ifdef REU
#ifdef HUN
    hun_on = 1;
    hun_set(1);                                         /* clavier HUN au depart */
    draw_status();
#endif
    *(unsigned char *)0x03BC = 0;                       /* led.s : 1 = l'Ultimate n'a pas repondu, plus d'essais */
    led_theme(4);                                       /* molette : sensibilite 1 */
    led_theme(theme_no);                                /* leds : couleur du theme de depart */
    led_theme(6);                                       /* clavier eteint : rien a enregistrer */
    led_theme(7);                                       /* module SD (src/sd.s) en $CC00 */
    sd_ok = sd_probe() && !sd_getpath();                /* Ultimate present ET sa cible DOS repond (ancien firmware : pas de SD) */
    SD_PATH[0] = 0;                                     /* le repertoire de depart se choisit au premier usage */
    lp(0);
#endif
#ifdef CMDMODE
    CMDMARK(6);
    cmd_save_sp();
    cmd_run();
    cmd_leave();
#endif
    /* repere pour les outils de test : adresses du texte et de sa longueur */
    *(unsigned *)0x02AB = (unsigned)text;
    *(unsigned *)0x02AD = (unsigned)&doclen;
#ifdef REU
    clk_t = (unsigned char)(PEEK(0xA2) + 6);       /* az elso lekerdezes azonnal (250 jiffy telt el) */
#endif
    for (;;) {
        poll_mouse();
#ifdef REU
        if (nmi_hit) { nmi_hit = 0; restore_key(); }
#endif
        if (wheel) {
            for (; wheel_n; --wheel_n) handle_key(wheel == 4 ? 0x91 : 0x11);
            wheel = 0;
            POKE(198, 0);                       /* les impulsions de la molette se lisent comme des touches : */
            joy_hold = 6;                       /* purge du tampon, puis quelques images sans touches */
#ifdef REU
            maybe_slide();
#endif
        }
        if (clicked) {
            KB_TOUCH();
            handle_click();
#ifdef REU
            maybe_slide();
#endif
        }
        key = read_key();
        if (key) {
            KB_TOUCH();                         /* 2 s csend utan igazodik a billentyuzet-LED */
            handle_key(key);
#ifdef REU
            maybe_slide();
#endif
        }
#ifdef REU
        /* Billentyuzet-LED : vilagit, ha van mentetlen valtozas ; mentes utan azonnal kialszik,
           bekapcsolni csak szunetben kapcsol (egy hivas kb. 1 s). */
        if ((dirty != 0) != led_kb && (!dirty || !kb_idle)) {
            led_kb = dirty != 0;
            led_theme(led_kb ? 5 : 6);
        }
#endif
#ifdef REU
        if (ix_go && kb_idle < 85) ix_tick();   /* szunetben: hatter-indexeles */
        if (sd_ok && (unsigned char)(PEEK(0xA2) - clk_t) >= 250) clock_draw();      /* ora a menusorban (csak Ultimate-en), kb. 5 mp-enkent (250 jiffy) */
#endif
        blink_cursor();
#ifdef REU
        if (!has_selection()) sel_rvs = sel_hide = 0;
        else if (sel_rvs && ((PEEK(0xA2) & 0x20) != 0) != sel_hide) {      /* RVS szoveget tartalmazo kijeloles : a kurzorral azonos sebessegu villogas */
            sel_hide = (PEEK(0xA2) & 0x20) != 0;
            draw_lines(line_of(sel_lo()), line_of(sel_hi()));
        }
#endif
    }
}
