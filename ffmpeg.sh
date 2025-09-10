# helpers
ffprobe-get-property() {
    ffprobe -v quiet -select_streams $1 -show_entries stream=$2 -of default=noprint_wrappers=1:nokey=1 "$3"
}

# compression
ffmpeg-8mb() {
    ffmpeg-compress "$1" 8000000
}

ffmpeg-10mb() {
    ffmpeg-compress "$1" 10000000
}

ffmpeg-25mb() {
    ffmpeg-compress "$1" 25000000
}

ffmpeg-100mb() {
    ffmpeg-compress "$1" 100000000
}

ffmpeg-compress() {
    # bitrate and duration
    ba=$(ffprobe-get-property "a:0" "bit_rate" "$1")
    bv=$(ffprobe-get-property "v:0" "bit_rate" "$1")
    dura=$(ffprobe-get-property "a:0" "duration" "$1")
    durv=$(ffprobe-get-property "v:0" "duration" "$1")

    # zero missing audio/video properties so that either is optional
    [[ -z "$ba" ]] && ba=0
    [[ -z "$bv" ]] && bv=0
    [[ -z "$dura" ]] && dura=0
    [[ -z "$durv" ]] && durv=0

    # if both are missing though, error
    if [[ -z "$ba" && -z "$bv" ]]; then
        echo "Could not retrieve audio or video stream information. Is this a media file at all?"
        return 1
    fi

    # convert bitrates from bits/sec to bytes/sec
    ba=$(bc -l <<< "$ba / 8")
    bv=$(bc -l <<< "$bv / 8")

    # calculate stream sizes
    ssa=$(bc -l <<< "$ba * $dura")
    ssv=$(bc -l <<< "$bv * $durv")
    sst=$(bc -l <<< "$ssa + $ssv")

    echo "ba: $ba bv: $bv dura: $dura durv: $durv"

    # no point in running if total stream size < target size
    if (( $(bc -l <<< "$sst < $2") )); then
        echo "Total stream size already less than the target size. No work needs to be done."
        return 0
    fi

    # get final info and throw into ffmpeg
    target_bv=$(printf "%.0f" $(bc -l <<< "(($2 - $ssa) / $durv) * 8"))
    file_name="${1%.*}"
    file_ext="${1##*.}"

    ffmpeg -i "$1" -b:v $target_bv -c:a copy "$file_name-compressed.$file_ext"
}

# mixing
ffmpeg-downmix-stereo() {
    ffmpeg -i $1 -i $2 -filter_complex amix=inputs=2:duration=longest:normalize=0 $3
}

ffmpeg-mix-stereo() {
    ffmpeg -i $1 -i $2 -filter_complex "[0:a][1:a]join=inputs=2:channel_layout=stereo[a]" -map "[a]" $3
}

# speed
ffmpeg-ntsc-speed() {
    ffmpeg-speedup "$1" "0.959" "23.976" "NTSC"
}

ffmpeg-ntsc-speed-pitched() {
    ffmpeg-speedup-pitched "$1" "0.959" "23.976" "NTSC"
}

ffmpeg-pal-speed() {
    ffmpeg-speedup "$1" "1.0427" "25" "PAL"
}

ffmpeg-pal-speed-pitched() {
    ffmpeg-speedup-pitched "$1" "1.0427" "25" "PAL"
}

ffmpeg-speedup() {
    # $1 - filename, $2 - speed multi, $3 - framerate, $4 - suffix
    pts_factor=$(bc -l <<< "1/$2")
    ba=$(ffprobe-get-property "a:0" "bit_rate" "$1")
    bv=$(ffprobe-get-property "v:0" "bit_rate" "$1")
    ffmpeg-filter-rate "$1" \
        "[0:v]setpts=$pts_factor*PTS[v]" \
        "[0:a]atempo=$2[a]" \
        "$3" "$4"
}

ffmpeg-speedup-pitched() {
    # $1 - filename, $2 - speed multi, $3 - framerate, $4 - suffix
    pts_factor=$(bc -l <<< "1/$2")
    ba=$(ffprobe-get-property "a:0" "bit_rate" "$1")
    bv=$(ffprobe-get-property "v:0" "bit_rate" "$1")
    sra=$(ffprobe-get-property "a:0" "sample_rate" "$1")
    ffmpeg-filter-rate "$1" \
        "[0:v]setpts=$pts_factor*PTS[v]" \
        "[0:a]asetrate=$sra*$2,aresample=${sra}[a]" \
        "$3" "$4"
}

ffmpeg-filter-rate() {
    # $1 - filename, $2 - video filter, $3 - audio filter, $4 - framerate, $5 - suffix
    has_audio=$(ffprobe-get-property "a:0" "codec_type" "$1" | grep -q '^audio$' && echo 1 || echo 0)
    has_video=$(ffprobe-get-property "v:0" "codec_type" "$1" | grep -q '^video$' && echo 1 || echo 0)

    file_name="${1%.*}"
    file_ext="${1##*.}"

    if [ "$has_audio" -eq 1 ] && [ "$has_video" -eq 1 ]; then
        ffmpeg -i "$1" -r "$4" -filter_complex "$2;$3" -map "[v]" -map "[a]" -b:a $ba -b:v $bv "$file_name-$5.$file_ext"
    elif [ "$has_audio" -eq 1 ]; then
        ffmpeg -i "$1" -filter_complex "$3" -map "[a]" -b:a $ba "$file_name-$5.$file_ext"
    elif [ "$has_video" -eq 1 ]; then
        ffmpeg -i "$1" -r "$4" -filter_complex "$2" -map "[v]" -b:v $bv "$file_name-$5.$file_ext"
    fi
}

# misc
ffmpeg-check-dual-mono() {
    if [ ! -f "$1" ]; then
        echo "Not a file"
        return 1
    fi

    channels_property=$(ffprobe-get-property "a:0" "channels" "$1")
    if [ "$channels_property" = "1" ]; then
        echo "Audio file is mono (1 channel)"
        return 0
    fi
    if [ "$channels_property" != "2" ]; then
        echo "Audio file is not stereo. Not proceeding"
        return 0
    fi

    unique_md5s=$(ffmpeg -loglevel 8 -i "$1" -filter_complex "[0:a]channelsplit=channel_layout=stereo[left][right]" -map "[left]" -f md5 - -map "[right]" -f md5 - | uniq | wc -l)
    if [ $unique_md5s -eq 1 ]; then
        echo "Audio file is dual mono (2 identical channels)"
    else
        echo "Audio file is not dual mono (multiple different channels)"
    fi
}


ffmpeg-join() {
    echo "file '$1'" >> filelist.txt

    ext="${1##*.}"
    first_mime=$(file --mime-type -b $1)

    for f in "${@:2}"; do
        mime="${f##*.}"
        if [ "$mime" != "$first_mime" ]; then
            echo "File types do not all match"
            rm filelist.txt
            exit 1
        fi

        echo "file '$f'" >> filelist.txt
    done

    ffmpeg -f concat -safe 0 -i filelist.txt -c copy "output.$ext"
    rm filelist.txt
}

ffmpeg-rmjoin() {
    ffmpeg-join "${@:1}"

    for f in "${@:1}"; do
        rm "$f"
    done
}

ffmpeg-remove-black-bars() {
    vid_ext="${1##*.}"
    cropvalue=`ffmpeg -i "$1" -ss 1 -vframes 10 -vf cropdetect -f null - 2>&1 | awk '/crop/ { print $NF }' | tail -1`
    echo "Cropping to $cropvalue"
    ffmpeg -i "$1" -vf $cropvalue -c:a copy "output.${vid_ext}"
    mv "output.${vid_ext}" "$1"
}

ffmpeg-still() {
    ffmpeg -loop 1 -i "$1" -i "$2" -shortest -c:a copy output.mp4
}
