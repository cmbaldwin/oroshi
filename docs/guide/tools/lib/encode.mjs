// ffmpeg helpers: capture → MP4 (H.264 High, yuv420p, faststart, no audio) and WebP posters.
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

export const ENCODE_DEFAULTS = { fps: 30, crf: 26, preset: "slow", tune: "animation" };

const ff = (args) => execFileSync("ffmpeg", ["-hide_banner", "-loglevel", "error", "-y", ...args], { stdio: "inherit" });

function x264(out, { fps, crf, preset, tune }) {
  return [
    "-vf", `fps=${fps},scale=in_range=pc:out_range=tv,format=yuv420p`, "-pix_fmt", "yuv420p", "-color_range", "tv", "-c:v", "libx264", "-profile:v", "high", "-preset", preset,
    ...(tune ? ["-tune", tune] : []), "-crf", String(crf), "-movflags", "+faststart", "-an", out
  ];
}

/** Encode a capture result (from lib/capture.mjs) to an MP4. */
export function encode(result, out, opts = {}) {
  const o = { ...ENCODE_DEFAULTS, ...opts };
  fs.mkdirSync(path.dirname(out), { recursive: true });
  if (result.kind === "cdp") {
    ff(["-f", "concat", "-safe", "0", "-i", result.list, ...x264(out, o)]);
  } else {
    ff(["-ss", String(result.trimStart || 0), "-i", result.file, ...x264(out, o)]);
  }
  return out;
}

/** Poster: a WebP of a frame (an existing image file, or time t of an MP4). */
export function poster({ image, video, t = 0 }, out, { quality = 80, width = 1440 } = {}) {
  fs.mkdirSync(path.dirname(out), { recursive: true });
  const png = out.replace(/\.webp$/, ".tmp.png");
  if (image) ff(["-i", image, "-vf", `scale=${width}:-2:flags=lanczos`, png]);
  else ff(["-ss", String(t), "-i", video, "-frames:v", "1", "-vf", `scale=${width}:-2:flags=lanczos`, png]);
  execFileSync("cwebp", ["-quiet", "-q", String(quality), "-m", "6", png, "-o", out]);
  fs.rmSync(png);
  return out;
}

export function probe(file) {
  const json = execFileSync("ffprobe", ["-v", "error", "-show_entries", "format=duration,size:stream=width,height,r_frame_rate,codec_name,profile,pix_fmt",
    "-of", "json", file]).toString();
  const { format, streams } = JSON.parse(json);
  const v = streams[0];
  return { duration: +(+format.duration).toFixed(2), sizeMB: +(format.size / 1048576).toFixed(2), width: v.width, height: v.height,
    fps: v.r_frame_rate, codec: `${v.codec_name} ${v.profile} ${v.pix_fmt}` };
}
