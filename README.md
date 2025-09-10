# ffmpeg-functions
Various shell utility functions for FFMPEG that might prove useful to someone.

### Compression
``ffmpeg-compress`` - Compress a video close to a target size in bytes. Below are derivative functions.<br>
``ffmpeg-8mb`` - Compress a video to ~8 MB.<br>
``ffmpeg-10mb`` - Compress a video to ~10 MB.<br>
``ffmpeg-25mb`` - Compress a video to ~25 MB.<br>
``ffmpeg-100mb`` - Compress a video to ~100 MB.<br>

### Mixing
``ffmpeg-downmix-stereo`` - Downmix two audio files into one stereo audio file at a given output path.<br>
``ffmpeg-mix-stereo`` - Mix two mono (ideally left/right split) audio files into one stereo audio file at a given output path.

### Speed
``ffmpeg-filter-rate`` - Applies a video filter, audio filter, and framerate to a media file as needed and a given suffix to the resultant file name. Exists solely as a utility for all of the following functions.<br>
``ffmpeg-speedup`` - Apply a speed multiplier and framerate to a media file and a given suffix to the resultant file name. Still mostly exists as just a utility for the following two functions, but could have a legitimate use by itself.<br>
``ffmpeg-ntsc-speed`` - Apply NTSC speed and framerate to a PAL media file.<br>
``ffmpeg-pal-speed`` - Apply PAL speed and framerate to a NTSC media file.<br>
``ffmpeg-speedup-pitched`` - ``ffmpeg-speedup`` but with a pitch shift.<br>
``ffmpeg-ntsc-speed-pitched`` - ``ffmpeg-ntsc-speed`` but with a pitch shift.<br>
``ffmpeg-pal-speed-pitched`` - ``ffmpeg-pal-speed`` but with a pitch shift.<br>

### Misc
``ffmpeg-check-dual-mono`` - Check if a media file with stereo audio is actually dual mono.<br>
``ffmpeg-join`` - Attempt to join a set of media files of the same type into one.<br>
``ffmpeg-rmjoin`` - ``ffmpeg-join`` but the given files are removed after being joined.<br>
``ffmpeg-remove-black-bars`` - Attempt to crop out (remove) black bars from a video.<br>
``ffmpeg-still`` - Produce a video from an audio file and still image.<br>
