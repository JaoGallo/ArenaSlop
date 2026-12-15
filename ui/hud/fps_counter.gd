extends Label

const WARMUP_SECONDS: float = 5.0
const SAMPLE_SECONDS: float = 10.0

var elapsed: float = 0.0
var sample_elapsed: float = 0.0
var frames: int = 0
var average_fps: float = 0.0
var finished: bool = false


func _process(delta: float) -> void:
    elapsed += delta
    if not finished and elapsed >= WARMUP_SECONDS:
        sample_elapsed += delta
        frames += 1
        if sample_elapsed >= SAMPLE_SECONDS:
            average_fps = float(frames) / sample_elapsed
            finished = true
            print("BASELINE_FPS: %.1f" % average_fps)

    text = "FPS: %d" % Engine.get_frames_per_second()
    if finished:
        var result: String = "PASS" if average_fps >= 60.0 else "BELOW TARGET"
        text += "\nAverage: %.1f FPS | %s" % [average_fps, result]
    elif elapsed < WARMUP_SECONDS:
        text += "\nWarm-up..."
    else:
        text += "\nSampling: %d / %d s" % [int(sample_elapsed), int(SAMPLE_SECONDS)]
