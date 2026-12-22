/* The text print (Text / Wide) : included in overlay 2, or (26f-U, CMDMODE) in overlay 20 */
/* Mode texte de l'imprimante : lettre de base des codes 128 à 180
   (œ Œ -> O ; « » ° € -> espace). */

static unsigned char to_printer(unsigned char c)
{
    if (c >= 182) return "\"\"\"''--*"[c - 182];                /* tipografiai jelek : ASCII kozelites */
    if (c >= 128) {
        c -= 128;
        if (c == 28 || c == 29) return 'O';
        if (c < sizeof accent_base - 1) c = (unsigned char)accent_base[c];
        else return ' ';
    }
    if (c >= 'a' && c <= 'z') return c - 0x20;
    if (c >= 'A' && c <= 'Z') return c + 0x80;
    return c;
}

static void t_out(unsigned char n)              /* a line of the text print (26f-U : only on the chosen pages) */
{
    if (pg_line(1) & 1) { pr_send(outbuf, n); pr_byte(CR); }
}
static void print_text(unsigned char wide)
{
    unsigned char limit = wide ? WIDE_COLS : TEXT_COLS, left = wide ? WIDE_LEFT : TEXT_LEFT, n, k;
    unsigned p = 0, word, w, q;
    unsigned char *line = outbuf;              /* tampon graphique, libre en mode texte */
    if (wide) pr_byte(14);
    memset(line, ' ', left);
    n = left;
#ifdef REU
    while (print_ok && !pg_stop && !stop_pressed()) {
        if (p >= doclen) {
            if (!print_more()) break;
            p = 0;
            continue;
        }
#else
    while (p < doclen && print_ok && !stop_pressed()) {
#endif
        if (IS_MARK(text[p]) || (text[p] < ' ' && text[p] != CR)) { ++p;
            continue; }
        if (text[p] == CR) {
            t_out(n); n = left; ++p;

            continue;
        }
        /* longueur visible du mot suivant (espace comprise) */
        w = 0;
        for (word = p; word < doclen && text[word] != CR; ++word) {
            if (IS_MARK(text[word])) continue;
            ++w;
            if (text[word] == ' ') { ++word; break; }
        }
        if (n - left + w > limit && n > left) { t_out(n); n = left; }
        for (q = p; q < word; ++q) {
            if (IS_MARK(text[q])) continue;
            if (n - left == limit) { t_out(n); n = left; }
            line[n++] = to_printer(text[q]);
        }
#ifdef REU
        pg_add(PGB(word - p));
#endif
        p = word;
    }
    if (n > left) t_out(n);
#ifndef CMDMODE
    for (k = 0; k < TEAR_TEXT; ++k) pr_byte(CR);
#endif
    if (wide) pr_byte(15);
}
