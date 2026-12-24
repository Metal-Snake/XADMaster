# Zstandard decoder

From [Zstandard](https://github.com/facebook/zstd) 1.6.0 (BSD licence, see `LICENSE`), used by
`XADZstandardHandle`. No changes.

- `zstddeclib.c`: the decoder in one file, made by `create_single_file_decoder.sh` in
  `build/single_file_libs` of the release.
- `zstd.h`, `zstd_errors.h`: from `lib`.

To update, repeat this with the new release.
