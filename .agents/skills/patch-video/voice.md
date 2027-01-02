# The narrator's voice

`$PATCH_VOICE` is a folder outside the repo (the owner's PC: skill `setup`, Windows section):
`venv/`, `model-base/`, `voice/rival.wav` + `rival.txt` (about 9 s of the approved voice and its exact words), `hf/`, `tmp/`.
Run with `HF_HOME=$PATCH_VOICE/hf HF_HUB_OFFLINE=1 TEMP=$PATCH_VOICE/tmp TMP=$PATCH_VOICE/tmp PYTHONIOENCODING=utf-8`.
Messages about SoX and flash-attn are harmless. It needs about 5 GB of video memory; 8 short takes take about 2 minutes.

## How it works
- `model-base` (Qwen3-TTS-12Hz-1.7B-Base, Apache-2.0, 4.5 GB) speaks any line in the voice of `voice/<name>.wav`, so single lines can be redone and still match.
- The takes copy the sample's **manner** as well as its sound: the sample should be delivered the way the notes should be.

## Setting it up again (ask the owner before any download)
Python 3.12 venv; `pip install qwen-tts soundfile pillow`; torch with CUDA from pytorch.org's index; the model with `huggingface_hub.snapshot_download`.

## A new voice
1. The VoiceDesign model (Qwen3-TTS-12Hz-1.7B-VoiceDesign, `model/`) makes a voice from a description: `generate_voice_design(text, language, instruct)`.
   Describe age, pitch, accent, temper. An original character only: no real person, no actor's name.
2. Make 2-3 samples, let the owner pick, save 8-12 s of the pick as `voice/<name>.wav` with its exact words in `voice/<name>.txt`; then `narrate.py --voice <name>`.

**Alfred = `butler`** (owner's pick, 31 Dec 2026; read the December 29-31 notes and the endgame showcase). His description: "A British butler in his sixties with a crisp, upper-class
English accent. Deep, smooth, composed voice. Deadpan and politely sardonic, precise diction, measured pauses."

The rival's description: "A young man in his early twenties with a low, smooth baritone voice and an American accent. Cold, detached and brooding. Quiet
intensity, clipped sentences, open contempt and scorn for the listener, never raises his voice."

## What was tried
- Windows' own voices: the owner called them terrible.
- VoiceDesign for the whole narration in one take: the voice was right, but the sarcastic jabs landed badly and no line could be redone alone, because each
  call gives a slightly different voice. Hence the saved sample and takes per line.
