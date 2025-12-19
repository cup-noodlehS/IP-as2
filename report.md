## Exercise 3C - Motion Image Compression

### 1) Background of the Problem
This exercise implements and evaluates a simplified "motion-JPEG / MPEG-like" compression scheme for grayscale image sequences. Each frame is processed in 8×8 blocks using JPEG-style DCT transform coding (DC shift, DCT, quantisation, zig-zag ordering), and then a temporal stage reduces bitrate further by only transmitting blocks that have changed significantly relative to a reference (previous) frame. The goal is to reconstruct frames at the decoder from Huffman-coded coefficient streams while balancing compression ratio (total bytes transmitted) against reconstruction quality (blocking artifacts, blur, and temporal "ghosting" when changes are missed).

### 2) Procedure
The provided encoder (`A2 code/2B/jpeg_8x8.m`, `A2 code/2B/simple_mpeg.m`) performs block DCT coding and then selectively encodes blocks based on a per-block difference measure. For each 8×8 block, the encoder computes an error metric against the corresponding 8×8 block from the reference frame and compares it to a tolerance. If the error exceeds tolerance (or if the frame is a keyframe), the block is JPEG-coded: pixels are DC-shifted by 128, transformed using the DCT, and quantised with the base JPEG quantisation matrix scaled by a quality-dependent factor (for `Q<=50`, scale `=50/Q`; else scale `=2-Q/50`). The quantised DC term is stored separately, and the remaining 63 AC coefficients are stored in zig-zag order. If the block is considered "unchanged", the encoder emits a block of all-zero coefficients; this is highly compressible after Huffman coding and also acts as a decoder-side flag meaning "do not update this block".

To reconstruct imagery, I implemented the inverse steps in the supplied decoder stubs (`A2 code/2B/djpeg_8x8.m`, `A2 code/2B/simple_dmpeg.m`). `djpeg_8x8.m` rebuilds the 8×8 quantised coefficient matrix by placing the DC coefficient at (1,1) and "unzipping" the 63 AC coefficients back into the remaining entries using the same zig-zag traversal as the encoder. It then reverses quantisation (multiply by the scaled quantisation table), applies the inverse DCT (`idct`), and finally reverses the DC shift (+128) before converting back to `uint8`. `simple_dmpeg.m` decodes the Huffman bitstream (`Huff06.m`) into DC/AC coefficient arrays, iterates through blocks in raster order, and updates only those blocks whose DC/AC coefficients are not all zero; unchanged blocks are copied from the previous reconstructed frame.

### 3) Results & Discussion
**Effect of JPEG quality factor (`Q`) on single 8×8 blocks.** Running `A2 code/2B/jpeg_8x8_test.m` with high quality (e.g., `Q=80`) typically produces small per-pixel errors (the assignment notes a rough worst-case of about ±10 graylevels for the test patches), while lower `Q` increases quantisation step sizes, zeroes out more high-frequency coefficients, and produces stronger artifacts (loss of sharp edges and "blocky" ringing). On the synthetic edge patch in the test script, high `Q` preserves edge structure, while low `Q` visibly smears/quantises boundaries because the high-frequency DCT terms that represent sharp transitions are more heavily quantised.

Figures 1–3 show the two `jpeg_8x8_test` cases (random 8×8 patch and synthetic “edge blocks”) for three different `Q` values. The trend is as expected: reconstruction error increases as `Q` decreases because the quantisation step becomes coarser, zeroing more high-frequency AC coefficients. This is especially visible on the synthetic edge patch, where low `Q` introduces clear blocking/ringing around the sharp transitions.

Summary of measured RMS errors from the test titles:

| Q | Random patch RMS | Edge patch RMS |
|---:|-----------------:|---------------:|
| 80 | 8.02 | 6.24 |
| 40 | 24.56 | 20.66 |
| 20 | 40.62 | 27.91 |

**Figure 1(a): Random patch, Q=80 (rms 8.02).**  
![](figures/jpeg_8x8_test/jpeg_rand_q80_figure_2.png)

**Figure 1(b): Edge patch, Q=80 (rms 6.24).**  
![](figures/jpeg_8x8_test/jpeg_rand_q80_figure_1.png)

**Figure 2(a): Random patch, Q=40 (rms 24.56).**  
![](figures/jpeg_8x8_test/jpeg_rand_q40_figure_2.png)

**Figure 2(b): Edge patch, Q=40 (rms 20.66).**  
![](figures/jpeg_8x8_test/jpeg_rand_q40_figure_1.png)

**Figure 3(a): Random patch, Q=20 (rms 40.62).**  
![](figures/jpeg_8x8_test/jpeg_rand_q20_figure_1.png)

**Figure 3(b): Edge patch, Q=20 (rms 27.91).**  
![](figures/jpeg_8x8_test/jpeg_rand_q20_figure_2.png)

**Effect of change tolerance on temporal coding.** The MPEG-like stage in `A2 code/2B/mpeg_test.m` uses keyframes every 10 frames (full-frame encoding) and difference frames otherwise, where only blocks with error above the tolerance are transmitted. Increasing tolerance reduces the number of updated blocks and therefore lowers the transmitted byte count; however, it can cause temporal artifacts such as "ghosting" (moving objects leave behind stale blocks from the previous reconstruction) or "tearing" at motion boundaries where some blocks update and adjacent blocks do not. Decreasing tolerance makes the encoder more sensitive, improving reconstruction fidelity but increasing bitrate because more blocks are JPEG-coded and Huffman-coded.

**Quality (`Q`) vs. total bytes in the sequence.** With a fixed tolerance, decreasing `Q` usually decreases the total number of bytes because quantisation produces more zeros and smaller-magnitude coefficients, which Huffman coding compresses more effectively. The trade-off is increased spatial distortion within updated blocks (more blocking and loss of detail). The assignment's reference suggests that with `Q=80` and `Tolerance=5`, the total compressed size for the provided 100-frame `newsreader` sequence should be around **553,000 bytes** (your result may vary slightly depending on implementation details).

Figures 4–5 show the MPEG-like scheme for the provided `newsreader` sequence using `Q=80` and `Tolerance=5`. As expected, the keyframe (Figure 4) transmits a full-frame update, while later difference frames (Figure 5) transmit sparse 8×8 updates concentrated around the moving face/upper body region. This sparse “Transmitted Data” explains the bitrate reduction for difference frames, while the “Reconstructed” image remains visually close to the input aside from mild block artifacts inside updated regions.

**Figure 4: Frame 1 (keyframe), Q=80, Tolerance=5.** Transmitted: 31,383 bytes; Reconstructed total so far: 31,383 bytes.  
![](figures/mpeg_test/q_80_t_5/frame_01.png)

**Figure 5: Frame 8 (difference frame), Q=80, Tolerance=5.** Transmitted: 3,674 bytes; Reconstructed total so far: 58,437 bytes.  
![](figures/mpeg_test/q_80_t_5/frame_08.png)

Note: you generally do not need to include a full rendered video in the report. The assignment (and the sample report) typically uses representative screenshots from `mpeg_test.m` (e.g., a keyframe and a later difference frame) plus the final total byte counts for different parameter settings.

**Figure 6: Frame 100 (final), Q=80, Tolerance=5.** Final reconstructed total: **552,853 bytes**.  
![](figures/mpeg_test/q_80_t_5/frame_100.png)

**TODO (you): run the parameter sweep requested by the assignment.** Repeat the full run (no pause) for:
- `Q=80, Tolerance=2` (expect higher total bytes, fewer missed updates)
- `Q=80, Tolerance=10` (expect lower total bytes, more ghosting/missed motion)
- `Q=40, Tolerance=5` (expect lower total bytes, more spatial artifacts)
For each run, capture 2 screenshots (frame 1 + frame ~8) and the final total bytes. Add them as Figures 7–12 (or replace/renumber Figures 4–6 if your instructor expects exactly one setting).

Fill this table from your runs (final frame total bytes):

| Q | Tolerance | Total bytes (100 frames) | Notes (ghosting/artifacts) |
|---:|---------:|--------------------------:|----------------------------|
| 80 | 5 | 552,853 | baseline (matches ~553k target) |
| 80 | 2 | _____ | |
| 80 | 10 | _____ | |
| 40 | 5 | _____ | |

### 4) Comments & Conclusion
Overall, the best perceptual trade-off on the provided sequence is typically achieved with a relatively high JPEG quality (around `Q≈80`) and a moderate change tolerance (around `Tolerance≈5`): spatial artifacts remain limited inside updated blocks, and the tolerance is high enough to suppress noise-driven updates while still tracking most meaningful motion. Lowering `Q` can significantly reduce bitrate due to stronger quantisation (more zeros for Huffman coding) but introduces obvious block artifacts; increasing tolerance further reduces bitrate but risks temporal artifacts because unchanged blocks are reused even when subtle motion is present.

The main limitation of this simplified scheme is that it is not motion-compensated: blocks are compared and copied only at the same spatial location, so even small object or camera motion can require many blocks to update (or otherwise produces ghosting). Additionally, using independent 8×8 block decisions can create blocking discontinuities at boundaries, and fixed keyframes every 10 frames can be suboptimal (either wasting bits on easy scenes or allowing drift in hard scenes). Improvements would include motion estimation/compensation, overlapped or adaptive block sizes, smarter rate control (adaptive `Q` and tolerance), and more modern entropy coding and in-loop filtering to reduce block artifacts.

### References (optional)
- Wallace, G. K. (1992). The JPEG still picture compression standard. IEEE Transactions on Consumer Electronics, 38(1), xviii–xxxiv.
- Le Gall, D. (1991). MPEG: A video compression standard for multimedia applications. Communications of the ACM, 34(4), 46–58.
