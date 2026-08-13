"""
Local Speech & Body Language Analysis Server
=============================================
Runs entirely on the LOCAL MACHINE (laptop) - no cloud API is called.
All AI models are loaded from Hugging Face and run locally using `transformers`.

Models used (all from Hugging Face, run locally):
1. openai/whisper-base                         -> Speech-to-text (voice transcript)
2. j-hartmann/emotion-english-distilroberta-base -> Text emotion/sentiment classification
3. trpakov/vit-face-expression                  -> Facial expression recognition (per video frame)

How it works:
1. Flutter app sends the video file to this server over the local network (multipart/form-data)
2. Server extracts audio -> runs Whisper (speech-to-text) -> runs emotion classifier on the transcript
3. Server extracts sample frames from the video -> runs facial expression model on each frame
4. Server combines everything into the same JSON schema the Flutter app already expects
5. Server returns JSON back to the Flutter app over HTTP

Run with:
    pip install -r requirements.txt
    uvicorn server:app --host 0.0.0.0 --port 8000

-------------------------------------------------------------------------------
SECURITY HARDENING (MAESTRO threat-modeling framework, scoped to this app)
-------------------------------------------------------------------------------
This server is a single-agent AI system (Flutter client -> local AI model
server), not a multi-agent system, so the full MAESTRO taxonomy (built for
complex multi-agent deployments) does not apply wholesale. The relevant
MAESTRO layers and the mitigations implemented below are:

  Layer 3/6 (Agent Framework / Security & Compliance) - T40 Unauthorized
  Client Access: any device on the network could call this server. Fixed
  with a shared API key required on every request (see API_KEY / verify_api_key).

  Layer 4 (Deployment Infrastructure) - T4 Resource Overload: an attacker
  could send oversized files or flood the server with requests. Fixed with
  a file-size limit, file-type whitelist, and simple per-IP rate limiting.

  Layer 5 (Evaluation & Observability) - T8 Repudiation & Info Leakage:
  raw Python exceptions (file paths, library internals) were being returned
  directly to the client. Fixed by logging full details server-side only
  and returning a generic error message to the client.
-------------------------------------------------------------------------------
"""

import os
import shutil
import tempfile
import statistics
import logging
import time
from collections import Counter, defaultdict

import cv2
from fastapi import FastAPI, File, UploadFile, Header, HTTPException, Request
from fastapi.responses import JSONResponse
from moviepy.editor import VideoFileClip
from transformers import pipeline

# ---- Security config -------------------------------------------------------
# TODO: changing this to my own secret value, and set the same value in the
# Flutter app's speech_analysis_service.dart (apiKey variable).
API_KEY = "myapp2026secret"

MAX_FILE_SIZE_BYTES = 25 * 1024 * 1024  # 25 MB
ALLOWED_EXTENSIONS = {".mp4", ".mov", ".m4v", ".3gp", ".webm"}
RATE_LIMIT_WINDOW_SECONDS = 60
RATE_LIMIT_MAX_REQUESTS = 5

_request_log = defaultdict(list)  # client_ip -> [timestamps]

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
logger = logging.getLogger("speech_analysis_server")
# -----------------------------------------------------------------------------

app = FastAPI(title="Local Speech & Body Language Analyzer")


def verify_api_key(x_api_key: str = Header(default=None)):
    """Rejects any request that doesn't present the correct shared API key."""
    if x_api_key != API_KEY:
        logger.warning("Rejected request with invalid/missing API key.")
        raise HTTPException(status_code=401, detail="Invalid or missing API key.")


def check_rate_limit(request: Request):
    """Simple in-memory per-IP rate limiter (defense against resource overload)."""
    client_ip = request.client.host
    now = time.time()
    recent = [t for t in _request_log[client_ip] if now - t < RATE_LIMIT_WINDOW_SECONDS]
    if len(recent) >= RATE_LIMIT_MAX_REQUESTS:
        logger.warning(f"Rate limit exceeded for {client_ip}.")
        raise HTTPException(
            status_code=429,
            detail="Too many requests. Please wait a moment and try again.",
        )
    recent.append(now)
    _request_log[client_ip] = recent

print("Loading Hugging Face models locally... (this happens once at startup)")

# 1. Speech-to-text model (runs locally, no internet needed after first download)
asr_pipeline = pipeline(
    "automatic-speech-recognition",
    model="openai/whisper-base",
)

# 2. Text emotion/sentiment classification model
emotion_pipeline = pipeline(
    "text-classification",
    model="j-hartmann/emotion-english-distilroberta-base",
    top_k=None,
)

# 3. Facial expression recognition model (applied per video frame)
face_expression_pipeline = pipeline(
    "image-classification",
    model="trpakov/vit-face-expression",
)

print("All models loaded. Server is ready.")

# Maps the text-emotion model's labels to a simple positive/neutral/negative sentiment
EMOTION_TO_SENTIMENT = {
    "joy": "positive",
    "surprise": "positive",
    "neutral": "neutral",
    "sadness": "negative",
    "anger": "negative",
    "fear": "negative",
    "disgust": "negative",
}

FILLER_WORDS = ["um", "uh", "like", "you know", "so", "actually", "basically"]


def extract_audio(video_path: str, audio_path: str):
    clip = VideoFileClip(video_path)
    clip.audio.write_audiofile(audio_path, logger=None)
    duration = clip.duration
    clip.close()
    return duration


def analyze_voice(video_path: str, tmp_dir: str):
    audio_path = os.path.join(tmp_dir, "audio.wav")
    duration = extract_audio(video_path, audio_path)

    # Speech-to-text (runs the Whisper model locally)
    asr_result = asr_pipeline(audio_path)
    transcript = asr_result["text"].strip()

    # Estimate pace from word count / duration
    word_count = len(transcript.split())
    words_per_second = word_count / duration if duration > 0 else 0
    if words_per_second < 2.0:
        pace = "slow"
    elif words_per_second > 3.2:
        pace = "fast"
    else:
        pace = "normal"

    # Detect filler words in the transcript
    lower_transcript = transcript.lower()
    fillers_found = [w for w in FILLER_WORDS if w in lower_transcript]

    # Run emotion classification on the transcript text
    tone = "neutral"
    sentiment = "neutral"
    clarity_score = 60
    if transcript:
        emotions = emotion_pipeline(transcript[:512])[0]
        top_emotion = max(emotions, key=lambda e: e["score"])
        tone = top_emotion["label"]
        sentiment = EMOTION_TO_SENTIMENT.get(tone, "neutral")
        # Clarity heuristic: longer, fluent transcript with few fillers -> higher clarity
        filler_ratio = len(fillers_found) / max(word_count, 1)
        clarity_score = int(max(30, min(95, 90 - (filler_ratio * 200))))

    return {
        "transcript_summary": transcript[:300] if transcript else "No speech detected.",
        "tone": tone,
        "pace": pace,
        "clarity_score": clarity_score,
        "filler_words_detected": fillers_found,
        "sentiment": sentiment,
    }, duration


def analyze_body_language(video_path: str, num_frames: int = 8):
    cap = cv2.VideoCapture(video_path)
    total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    frame_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))

    if total_frames <= 0:
        cap.release()
        return {
            "posture": "Could not analyze (no frames found)",
            "eye_contact": "Unknown",
            "gestures": "Unknown",
            "facial_expression": "Unknown",
            "engagement_score": 0,
        }

    frame_indices = [int(total_frames * i / num_frames) for i in range(num_frames)]

    expressions = []
    confidences = []
    face_centered_count = 0
    faces_detected = 0

    face_cascade = cv2.CascadeClassifier(
        cv2.data.haarcascades + "haarcascade_frontalface_default.xml"
    )

    for idx in frame_indices:
        cap.set(cv2.CAP_PROP_POS_FRAMES, idx)
        ret, frame = cap.read()
        if not ret:
            continue

        # Face detection (used for a simple posture / eye-contact heuristic)
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        faces = face_cascade.detectMultiScale(gray, 1.1, 5)
        if len(faces) > 0:
            faces_detected += 1
            x, y, w, h = faces[0]
            face_center_x = x + w / 2
            if abs(face_center_x - frame_width / 2) < frame_width * 0.2:
                face_centered_count += 1

        # Facial expression recognition (Hugging Face model, run locally)
        frame_rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        tmp_frame_path = os.path.join(tempfile.gettempdir(), f"frame_{idx}.jpg")
        cv2.imwrite(tmp_frame_path, frame)
        try:
            result = face_expression_pipeline(tmp_frame_path)
            if result:
                expressions.append(result[0]["label"])
                confidences.append(result[0]["score"])
        finally:
            if os.path.exists(tmp_frame_path):
                os.remove(tmp_frame_path)

    cap.release()

    if not expressions:
        facial_expression = "No face detected clearly"
        avg_conf = 0
    else:
        most_common = Counter(expressions).most_common(1)[0][0]
        facial_expression = most_common
        avg_conf = statistics.mean(confidences) if confidences else 0

    centered_ratio = (face_centered_count / faces_detected) if faces_detected else 0
    eye_contact = "Good - facing the camera consistently" if centered_ratio > 0.6 else \
                  "Inconsistent - frequently looking away" if faces_detected else "Unknown"
    posture = "Stable and centered" if centered_ratio > 0.6 else \
              "Some movement / off-center framing" if faces_detected else "Unknown"

    engagement_score = int(max(10, min(95, (avg_conf * 60) + (centered_ratio * 40))))

    return {
        "posture": posture,
        "eye_contact": eye_contact,
        "gestures": "Estimated from frame sampling (dedicated gesture model not used)",
        "facial_expression": facial_expression,
        "engagement_score": engagement_score,
    }


@app.post("/analyze")
async def analyze(
    request: Request,
    video: UploadFile = File(...),
    x_api_key: str = Header(default=None),
):
    # 1. Authentication check (T40 - Unauthorized Client Access)
    verify_api_key(x_api_key)

    # 2. Rate limiting (T4 - Resource Overload)
    check_rate_limit(request)

    # 3. File type validation (T2 - malicious/unexpected file upload)
    ext = os.path.splitext(video.filename or "")[1].lower()
    if ext not in ALLOWED_EXTENSIONS:
        logger.warning(f"Rejected upload with disallowed extension: {ext}")
        raise HTTPException(
            status_code=400,
            detail=f"Unsupported file type. Allowed: {', '.join(ALLOWED_EXTENSIONS)}",
        )

    tmp_dir = tempfile.mkdtemp()
    # Use a fixed, sanitized filename rather than the client-supplied one
    # (defends against path traversal via a crafted filename).
    video_path = os.path.join(tmp_dir, f"upload{ext}")

    try:
        # 4. File size validation (T4 - Resource Overload), enforced while streaming
        size = 0
        with open(video_path, "wb") as f:
            while chunk := await video.read(1024 * 1024):
                size += len(chunk)
                if size > MAX_FILE_SIZE_BYTES:
                    raise HTTPException(
                        status_code=413,
                        detail=f"File too large. Max size is {MAX_FILE_SIZE_BYTES // (1024*1024)}MB.",
                    )
                f.write(chunk)

        logger.info(f"Processing upload from {request.client.host}, size={size} bytes.")

        voice_result, duration = analyze_voice(video_path, tmp_dir)
        body_result = analyze_body_language(video_path)

        overall_confidence = int(
            (voice_result["clarity_score"] + body_result["engagement_score"]) / 2
        )

        response = {
            "voice_analysis": voice_result,
            "body_language_analysis": body_result,
            "overall_summary": (
                f"The speaker's tone was largely {voice_result['tone']} with a {voice_result['pace']} "
                f"speaking pace. Facial expression analysis suggests "
                f"{body_result['facial_expression']} as the dominant expression, with "
                f"an engagement score of {body_result['engagement_score']}/100."
            ),
            "overall_confidence_score": overall_confidence,
        }
        logger.info(f"Analysis complete for request from {request.client.host}.")
        return JSONResponse(content=response)

    except HTTPException:
        raise
    except Exception as e:
        # 5. Safe error handling (T8 - Information Leakage): log full detail
        # server-side only, return a generic message to the client.
        logger.error(f"Analysis failed: {e}", exc_info=True)
        return JSONResponse(
            status_code=500,
            content={"error": "Analysis failed due to a server error. Please try again."},
        )
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


@app.get("/")
def health_check():
    return {"status": "Local analysis server is running"}
