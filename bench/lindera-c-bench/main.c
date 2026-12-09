/* Segments each line of stdin with lindera's C API and prints the time of
 * the segmentation loop.
 *
 *     a.out <dictionary>
 *
 * <dictionary> is the path of a built dictionary, such as the directory of
 * lindera-ipadic-<version>.zip. Like the Rust benches, which call
 * Segmenter::segment, it reads the surfaces of the tokens and not their
 * details: lindera_tokenizer_tokenize_surfaces.
 */

#define _POSIX_C_SOURCE 200809L

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "lindera.h"

/* Prints what failed with the message of the error, frees the error, and
 * exits with the code of a failure. */
static void fail(const char *what, LinderaStatus status, LinderaError *error) {
    LinderaStr message = lindera_error_message(error);

    fprintf(stderr, "%s: %s: %.*s\n", what, lindera_status_name(status), (int)message.len,
            (const char *)message.ptr);
    lindera_error_free(error);
    exit(1);
}

int main(int argc, char **argv) {
    LinderaTokenizerBuilder *builder = NULL;
    LinderaTokenizer *tokenizer = NULL;
    LinderaResult *result = NULL;
    LinderaSurfaces surfaces;
    LinderaError *error = NULL;
    LinderaStatus status;
    char **lines = NULL;
    size_t *lengths = NULL;
    size_t n_lines = 0;
    size_t capacity = 0;
    char *line = NULL;
    size_t line_capacity = 0;
    ssize_t length;
    size_t n_words = 0;
    struct timespec begin, end;
    const char *path;
    size_t i, j;

    if (argc != 2) {
        fprintf(stderr, "usage: %s <dictionary>\n", argv[0]);
        return 1;
    }
    /* The header this program was compiled with and the library it runs
     * with must be of the same interface. */
    if (lindera_abi_version() != LINDERA_ABI_VERSION) {
        fprintf(stderr, "lindera.h is of the interface %u, and the library of %u\n",
                (unsigned)LINDERA_ABI_VERSION, (unsigned)lindera_abi_version());
        return 1;
    }

    status = lindera_tokenizer_builder_new(&builder, &error);
    if (status != LINDERA_STATUS_OK) {
        fail("lindera_tokenizer_builder_new", status, error);
    }
    status = lindera_tokenizer_builder_set_dictionary(builder, (const uint8_t *)argv[1],
                                                      strlen(argv[1]), &error);
    if (status == LINDERA_STATUS_OK) {
        status = lindera_tokenizer_builder_build(builder, &tokenizer, &error);
    }
    lindera_tokenizer_builder_free(builder);
    if (status != LINDERA_STATUS_OK) {
        fail("building the tokenizer", status, error);
    }

    while ((length = getline(&line, &line_capacity, stdin)) != -1) {
        if (length > 0 && line[length - 1] == '\n') {
            line[--length] = '\0';
        }
        if (n_lines == capacity) {
            capacity = capacity ? capacity * 2 : 1024;
            lines = realloc(lines, capacity * sizeof(*lines));
            lengths = realloc(lengths, capacity * sizeof(*lengths));
            if (lines == NULL || lengths == NULL) {
                fprintf(stderr, "out of memory\n");
                return 1;
            }
        }
        lines[n_lines] = strdup(line);
        lengths[n_lines] = (size_t)length;
        n_lines++;
    }
    free(line);

    clock_gettime(CLOCK_MONOTONIC, &begin);
    for (i = 0; i < n_lines; i++) {
        status = lindera_tokenizer_tokenize_surfaces(tokenizer, (const uint8_t *)lines[i],
                                                     lengths[i], &result, &surfaces, &error);
        if (status != LINDERA_STATUS_OK) {
            fail("lindera_tokenizer_tokenize_surfaces", status, error);
        }
        n_words += surfaces.len;
        lindera_result_free(result);
    }
    clock_gettime(CLOCK_MONOTONIC, &end);
    printf("Elapsed-lindera-c: %.9f [sec]\n",
           (double)(end.tv_sec - begin.tv_sec) + (double)(end.tv_nsec - begin.tv_nsec) / 1e9);
    printf("%zu\n", n_words);

    /* With BENCH_TOKENS=<file>, write the tokens of every line after the
     * timed loop, one per line with an empty line after each input line, for
     * segmentation.py. The timed loop above is unchanged. */
    path = getenv("BENCH_TOKENS");
    if (path != NULL) {
        FILE *out = fopen(path, "w");

        if (out == NULL) {
            perror(path);
            return 1;
        }
        for (i = 0; i < n_lines; i++) {
            status = lindera_tokenizer_tokenize_surfaces(tokenizer, (const uint8_t *)lines[i],
                                                         lengths[i], &result, &surfaces, &error);
            if (status != LINDERA_STATUS_OK) {
                fail("lindera_tokenizer_tokenize_surfaces", status, error);
            }
            for (j = 0; j < surfaces.len; j++) {
                fprintf(out, "%.*s\n", (int)surfaces.surfaces[j].surface.len,
                        (const char *)surfaces.surfaces[j].surface.ptr);
            }
            fputc('\n', out);
            lindera_result_free(result);
        }
        fclose(out);
    }

    for (i = 0; i < n_lines; i++) {
        free(lines[i]);
    }
    free(lines);
    free(lengths);
    lindera_tokenizer_free(tokenizer);
    return 0;
}
