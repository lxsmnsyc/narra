// std/internal/digest. SHA-256 and SHA-1 block compression on the CPU's hash instructions (ARMv8
// SHA2 and SHA1 on arm64, SHA-NI on x86_64). Each function gives false when the CPU or the target
// has no such instructions, and std/digest then runs its portable code. The instructions are
// enabled per function, so the rest of the program is built for the default target.

#if (defined(__aarch64__) || defined(__arm64__)) && (defined(__clang__) || defined(__GNUC__))
#define NARRA_DIGEST_ARM 1
#include <arm_neon.h>
#if defined(__linux__)
#include <sys/auxv.h>
#endif
#if defined(__clang__)
#define NARRA_DIGEST_TARGET __attribute__((target("sha2")))
#else
#define NARRA_DIGEST_TARGET __attribute__((target("+sha2")))
#endif
#elif defined(__x86_64__) && (defined(__clang__) || defined(__GNUC__))
#define NARRA_DIGEST_X86 1
#include <immintrin.h>
#include <cpuid.h>
#define NARRA_DIGEST_TARGET __attribute__((target("sha,sse4.1,ssse3")))
#endif

#if defined(NARRA_DIGEST_ARM) || defined(NARRA_DIGEST_X86)

static const uint32_t narra_digest_sha256_constants[64] = {
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
};

#endif

#if defined(NARRA_DIGEST_ARM)

static bool narra_digest_has_hardware(void) {
#if defined(__ARM_FEATURE_SHA2)
  return true;
#elif defined(__linux__)
  // HWCAP_SHA1 is bit 5 and HWCAP_SHA2 bit 6; the two kernels need both.
  const unsigned long wanted = (1UL << 5) | (1UL << 6);
  return (getauxval(AT_HWCAP) & wanted) == wanted;
#else
  return false;
#endif
}

NARRA_DIGEST_TARGET
static void narra_digest_sha256_blocks(uint32_t* state, const uint8_t* data, int64_t blocks) {
  uint32x4_t abcd = vld1q_u32(state);
  uint32x4_t efgh = vld1q_u32(state + 4);
  for (int64_t block = 0; block < blocks; block++, data += 64) {
    const uint32x4_t saved_abcd = abcd;
    const uint32x4_t saved_efgh = efgh;
    uint32x4_t m0 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data)));
    uint32x4_t m1 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data + 16)));
    uint32x4_t m2 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data + 32)));
    uint32x4_t m3 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data + 48)));
    for (int group = 0; group < 16; group++) {
      const uint32x4_t words = vaddq_u32(m0, vld1q_u32(narra_digest_sha256_constants + 4 * group));
      const uint32x4_t previous = abcd;
      abcd = vsha256hq_u32(abcd, efgh, words);
      efgh = vsha256h2q_u32(efgh, previous, words);
      const uint32x4_t next = vsha256su1q_u32(vsha256su0q_u32(m0, m1), m2, m3);
      m0 = m1;
      m1 = m2;
      m2 = m3;
      m3 = next;
    }
    abcd = vaddq_u32(abcd, saved_abcd);
    efgh = vaddq_u32(efgh, saved_efgh);
  }
  vst1q_u32(state, abcd);
  vst1q_u32(state + 4, efgh);
}

NARRA_DIGEST_TARGET
static void narra_digest_sha1_blocks(uint32_t* state, const uint8_t* data, int64_t blocks) {
  uint32x4_t abcd = vld1q_u32(state);
  uint32_t e = state[4];
  for (int64_t block = 0; block < blocks; block++, data += 64) {
    const uint32x4_t saved_abcd = abcd;
    const uint32_t saved_e = e;
    uint32x4_t m0 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data)));
    uint32x4_t m1 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data + 16)));
    uint32x4_t m2 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data + 32)));
    uint32x4_t m3 = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(data + 48)));
    for (int group = 0; group < 20; group++) {
      uint32_t constant = 0x5a827999;
      if (group >= 15) constant = 0xca62c1d6;
      else if (group >= 10) constant = 0x8f1bbcdc;
      else if (group >= 5) constant = 0x6ed9eba1;
      const uint32x4_t words = vaddq_u32(m0, vdupq_n_u32(constant));
      const uint32_t next_e = vsha1h_u32(vgetq_lane_u32(abcd, 0));
      if (group < 5) abcd = vsha1cq_u32(abcd, e, words);
      else if (group < 10) abcd = vsha1pq_u32(abcd, e, words);
      else if (group < 15) abcd = vsha1mq_u32(abcd, e, words);
      else abcd = vsha1pq_u32(abcd, e, words);
      e = next_e;
      const uint32x4_t next = vsha1su1q_u32(vsha1su0q_u32(m0, m1, m2), m3);
      m0 = m1;
      m1 = m2;
      m2 = m3;
      m3 = next;
    }
    abcd = vaddq_u32(abcd, saved_abcd);
    e += saved_e;
  }
  vst1q_u32(state, abcd);
  state[4] = e;
}

#elif defined(NARRA_DIGEST_X86)

static bool narra_digest_has_hardware(void) {
  unsigned int eax = 0, ebx = 0, ecx = 0, edx = 0;
  if (!__get_cpuid(1, &eax, &ebx, &ecx, &edx)) return false;
  // SSSE3 is bit 9 and SSE4.1 bit 19 of ECX in leaf 1; SHA is bit 29 of EBX in leaf 7.
  if ((ecx & (1u << 9)) == 0 || (ecx & (1u << 19)) == 0) return false;
  if (__get_cpuid_max(0, NULL) < 7) return false;
  __cpuid_count(7, 0, eax, ebx, ecx, edx);
  return (ebx & (1u << 29)) != 0;
}

NARRA_DIGEST_TARGET
static void narra_digest_sha256_blocks(uint32_t* state, const uint8_t* data, int64_t blocks) {
  const __m128i order = _mm_set_epi64x(0x0c0d0e0f08090a0bULL, 0x0405060700010203ULL);
  __m128i low = _mm_loadu_si128((const __m128i*)state);
  __m128i high = _mm_loadu_si128((const __m128i*)(state + 4));
  // The instructions take the state as ABEF and CDGH.
  low = _mm_shuffle_epi32(low, 0xB1);
  high = _mm_shuffle_epi32(high, 0x1B);
  __m128i abef = _mm_alignr_epi8(low, high, 8);
  __m128i cdgh = _mm_blend_epi16(high, low, 0xF0);
  for (int64_t block = 0; block < blocks; block++, data += 64) {
    const __m128i saved_abef = abef;
    const __m128i saved_cdgh = cdgh;
    __m128i m0 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)data), order);
    __m128i m1 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)(data + 16)), order);
    __m128i m2 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)(data + 32)), order);
    __m128i m3 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)(data + 48)), order);
    for (int group = 0; group < 16; group++) {
      __m128i words = _mm_add_epi32(
        m0, _mm_loadu_si128((const __m128i*)(narra_digest_sha256_constants + 4 * group)));
      cdgh = _mm_sha256rnds2_epu32(cdgh, abef, words);
      words = _mm_shuffle_epi32(words, 0x0E);
      abef = _mm_sha256rnds2_epu32(abef, cdgh, words);
      const __m128i next = _mm_sha256msg2_epu32(
        _mm_add_epi32(_mm_sha256msg1_epu32(m0, m1), _mm_alignr_epi8(m3, m2, 4)), m3);
      m0 = m1;
      m1 = m2;
      m2 = m3;
      m3 = next;
    }
    abef = _mm_add_epi32(abef, saved_abef);
    cdgh = _mm_add_epi32(cdgh, saved_cdgh);
  }
  low = _mm_shuffle_epi32(abef, 0x1B);
  high = _mm_shuffle_epi32(cdgh, 0xB1);
  _mm_storeu_si128((__m128i*)state, _mm_blend_epi16(low, high, 0xF0));
  _mm_storeu_si128((__m128i*)(state + 4), _mm_alignr_epi8(high, low, 8));
}

#define NARRA_DIGEST_SHA1_GROUPS(function, first, last) \
  for (; group < (last); group++) { \
    const __m128i sum = (group == 0) ? _mm_add_epi32(e, m0) : _mm_sha1nexte_epu32(previous, m0); \
    previous = abcd; \
    abcd = _mm_sha1rnds4_epu32(abcd, sum, function); \
    const __m128i next = _mm_sha1msg2_epu32(_mm_xor_si128(_mm_sha1msg1_epu32(m0, m1), m2), m3); \
    m0 = m1; \
    m1 = m2; \
    m2 = m3; \
    m3 = next; \
  }

NARRA_DIGEST_TARGET
static void narra_digest_sha1_blocks(uint32_t* state, const uint8_t* data, int64_t blocks) {
  const __m128i order = _mm_set_epi64x(0x0001020304050607ULL, 0x08090a0b0c0d0e0fULL);
  __m128i abcd = _mm_shuffle_epi32(_mm_loadu_si128((const __m128i*)state), 0x1B);
  __m128i e = _mm_set_epi32((int)state[4], 0, 0, 0);
  for (int64_t block = 0; block < blocks; block++, data += 64) {
    const __m128i saved_abcd = abcd;
    const __m128i saved_e = e;
    __m128i m0 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)data), order);
    __m128i m1 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)(data + 16)), order);
    __m128i m2 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)(data + 32)), order);
    __m128i m3 = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i*)(data + 48)), order);
    __m128i previous = abcd;
    int group = 0;
    NARRA_DIGEST_SHA1_GROUPS(0, 0, 5)
    NARRA_DIGEST_SHA1_GROUPS(1, 5, 10)
    NARRA_DIGEST_SHA1_GROUPS(2, 10, 15)
    NARRA_DIGEST_SHA1_GROUPS(3, 15, 20)
    e = _mm_sha1nexte_epu32(previous, saved_e);
    abcd = _mm_add_epi32(abcd, saved_abcd);
  }
  _mm_storeu_si128((__m128i*)state, _mm_shuffle_epi32(abcd, 0x1B));
  state[4] = (uint32_t)_mm_extract_epi32(e, 3);
}

#endif

// 1 when the CPU has the instructions, 0 when it has not, -1 before the first call. Racing
// threads compute the same answer, so a plain store is enough.
static int narra_digest_hardware_state = -1;

static bool narra_digest_hardware(void) {
#if defined(NARRA_DIGEST_ARM) || defined(NARRA_DIGEST_X86)
  if (narra_digest_hardware_state < 0) narra_digest_hardware_state = narra_digest_has_hardware() ? 1 : 0;
  return narra_digest_hardware_state == 1;
#else
  return false;
#endif
}

static bool narra_digest_compress_sha256(uint32_t* state, int64_t state_length, lstr* data, int64_t offset, int64_t blocks) {
#if defined(NARRA_DIGEST_ARM) || defined(NARRA_DIGEST_X86)
  // Gives false, changing nothing, without the instructions or when the arguments do not fit.
  if (!narra_digest_hardware() || state_length < 8 || offset < 0 || blocks < 0) return false;
  if (blocks > (data->len - offset) / 64) return false;
  narra_digest_sha256_blocks(state, (const uint8_t*)data->data + offset, blocks);
  return true;
#else
  (void)state; (void)state_length; (void)data; (void)offset; (void)blocks;
  return false;
#endif
}

static bool narra_digest_compress_sha1(uint32_t* state, int64_t state_length, lstr* data, int64_t offset, int64_t blocks) {
#if defined(NARRA_DIGEST_ARM) || defined(NARRA_DIGEST_X86)
  // Same contract as the SHA-256 function, for a state of 5 words.
  if (!narra_digest_hardware() || state_length < 5 || offset < 0 || blocks < 0) return false;
  if (blocks > (data->len - offset) / 64) return false;
  narra_digest_sha1_blocks(state, (const uint8_t*)data->data + offset, blocks);
  return true;
#else
  (void)state; (void)state_length; (void)data; (void)offset; (void)blocks;
  return false;
#endif
}
