# Local Speech & Body Language Analysis Server (Hugging Face - runs on your laptop)

Ye server **cloud API use nahi karta**. Sab models Hugging Face se ek dafa download hote hain
aur phir **aapke laptop par hi** (offline) chalte hain.

## Models Used (sab local machine par run hote hain)

| Purpose | Model | Source |
|---|---|---|
| Speech-to-Text | `openai/whisper-base` | Hugging Face |
| Text Emotion / Sentiment | `j-hartmann/emotion-english-distilroberta-base` | Hugging Face |
| Facial Expression Recognition | `trpakov/vit-face-expression` | Hugging Face |

Body language ke posture/eye-contact/gestures OpenCV ki basic face-detection (Haar Cascade)
se estimate kiye jate hain, kyunke koi lightweight dedicated "gesture" model Hugging Face par
easily available nahi hai — ye transparently code aur report dono mein mention kiya gaya hai.

## Setup Steps

1. **Python 3.10 ya 3.11 install karein** (agar nahi hai): https://www.python.org/downloads/

2. Terminal mein `local_server` folder open karein aur virtual environment banayein:
   ```
   python -m venv venv
   venv\Scripts\activate        (Windows)
   source venv/bin/activate     (Mac/Linux)
   ```

3. Dependencies install karein:
   ```
   pip install -r requirements.txt
   ```
   Note: Pehli dafa `torch` aur `transformers` install hone mein kaafi time (10-20 min) aur
   disk space (~3-4 GB) lag sakta hai — normal hai.

4. **ffmpeg install karein** (video se audio nikalne ke liye zaroori hai):
   - Windows: https://ffmpeg.org/download.html se download karein aur PATH mein add karein
   - Mac: `brew install ffmpeg`
   - Linux: `sudo apt install ffmpeg`

5. Server chalayein:
   ```
   uvicorn server:app --host 0.0.0.0 --port 8000
   ```
   Pehli dafa chalane par models Hugging Face se download honge (internet chahiye hoga
   sirf iss ek dafa ke liye). Uske baad sab offline chalega.

6. Apna laptop ka local IP address pata karein:
   ```
   ipconfig        (Windows - "IPv4 Address" dekhein)
   ifconfig        (Mac/Linux)
   ```
   Kuch is tarah hoga: `192.168.1.5`

7. Phone aur laptop **dono same WiFi network** par hone chahiye.

8. Flutter app ki `speech_analysis_service.dart` file mein `baseUrl` variable mein
   apna laptop ka IP address dalein (details neeche).

## Testing

Server chalne ke baad browser mein `http://localhost:8000` kholein — agar
`{"status": "Local analysis server is running"}` dikhe to server sahi chal raha hai.
