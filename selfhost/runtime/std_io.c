// Reads up to limit bytes of stdin (all of it when limit is negative) into a
// malloc'ed buffer. *fail is set on a read error.
static char* narra_io_slurp(int64_t limit, size_t* len, const char** fail) {
  size_t cap = 4096;
  char* buf = malloc(cap);
  *len = 0;
  *fail = buf ? NULL : "out of memory";
  while (!*fail && (limit < 0 || (int64_t)*len < limit)) {
    if (*len == cap) {
      char* bigger = realloc(buf, cap * 2);
      if (!bigger) { *fail = "out of memory"; break; }
      buf = bigger;
      cap *= 2;
    }
    size_t want = cap - *len;
    if (limit >= 0 && (int64_t)want > limit - (int64_t)*len) want = (size_t)(limit - (int64_t)*len);
    size_t got = fread(buf + *len, 1, want, stdin);
    *len += got;
    if (got == 0) {
      if (ferror(stdin)) *fail = strerror(errno);
      break;
    }
  }
  return buf;
}

// The next line without its "\n" (a "\r" stays). *out is NULL at the end of
// the input.
static bool narra_io_read_line(lstr** out, lstr** err) {
  *out = NULL;
  size_t cap = 128, n = 0;
  char* line = malloc(cap);
  if (!line) {
    *err = narra_io_fail("stdin", 5, "out of memory");
    return false;
  }
  int c;
  errno = 0;
  while ((c = fgetc(stdin)) != EOF && c != '\n') {
    if (n == cap) {
      char* bigger = realloc(line, cap * 2);
      if (!bigger) {
        free(line);
        *err = narra_io_fail("stdin", 5, "out of memory");
        return false;
      }
      line = bigger;
      cap *= 2;
    }
    line[n++] = (char)c;
  }
  if (c == EOF && (ferror(stdin) || n == 0)) {
    bool bad = ferror(stdin) != 0;
    free(line);
    if (bad) {
      *err = narra_io_fail("stdin", 5, strerror(errno ? errno : EIO));
      return false;
    }
    return true;
  }
  if (!narra_io_utf8((const unsigned char*)line, (int64_t)n)) {
    free(line);
    *err = narra_io_fail("stdin", 5, "line is not valid UTF-8");
    return false;
  }
  *out = lstr_new((int64_t)n);
  memcpy((*out)->data, line, (size_t)n);
  free(line);
  return true;
}

// Exactly count bytes.
static bool narra_io_read_exact(int64_t count, lstr** out, lstr** err) {
  if (count < 0) {
    *err = narra_io_fail("stdin", 5, "negative byte count");
    return false;
  }
  size_t len;
  const char* fail;
  char* buf = narra_io_slurp(count, &len, &fail);
  if (!fail && (int64_t)len < count) fail = "unexpected end of input";
  if (!fail && !narra_io_utf8((const unsigned char*)buf, (int64_t)len)) fail = "input is not valid UTF-8";
  if (fail) {
    free(buf);
    *err = narra_io_fail("stdin", 5, fail);
    return false;
  }
  *out = lstr_new((int64_t)len);
  memcpy((*out)->data, buf, len);
  free(buf);
  return true;
}

// The rest of the input.
static bool narra_io_read_all(lstr** out, lstr** err) {
  size_t len;
  const char* fail;
  char* buf = narra_io_slurp(-1, &len, &fail);
  if (!fail && !narra_io_utf8((const unsigned char*)buf, (int64_t)len)) fail = "input is not valid UTF-8";
  if (fail) {
    free(buf);
    *err = narra_io_fail("stdin", 5, fail);
    return false;
  }
  *out = lstr_new((int64_t)len);
  memcpy((*out)->data, buf, len);
  free(buf);
  return true;
}

static void narra_io_write(lstr* text) { fwrite(text->data, 1, (size_t)text->len, stdout); }

static void narra_io_write_error(lstr* text) { fwrite(text->data, 1, (size_t)text->len, stderr); }

static void narra_io_flush(void) { fflush(stdout); }

