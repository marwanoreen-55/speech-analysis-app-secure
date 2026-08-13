# UPDATED ARCHITECTURE: Local Hugging Face Models (No Cloud API)

Sir ki new requirement ke mutabiq, ab ye app **cloud API (Gemini) use nahi karti**.
Iski jagah AI models **Hugging Face se local machine (laptop) par** chalte hain, aur
Flutter app un models ko local network ke zariye call karti hai.

## New Architecture

```
Flutter App (phone)  --- HTTP (same WiFi) --->  Python Server (laptop)
                                                       |
                                          Hugging Face models run LOCALLY:
                                          - openai/whisper-base (speech-to-text)
                                          - j-hartmann/emotion-english-distilroberta-base (tone/sentiment)
                                          - trpakov/vit-face-expression (facial expression)
```

## Setup Order (dono karne hain)

### Step 1: Local Python Server chalayein (laptop par)
Poori details `local_server/README.md` mein hain. Short version:
```
cd local_server
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
uvicorn server:app --host 0.0.0.0 --port 8000
```

### Step 2: Apna laptop IP address nikalein
```
ipconfig
```
"IPv4 Address" dhoondein, e.g. `192.168.1.5`

### Step 3: Flutter app mein IP address set karein
`lib/services/speech_analysis_service.dart` file mein:
```dart
static const String baseUrl = 'http://192.168.1.5:8000/analyze';
```
`192.168.1.5` ko apne laptop ke asal IP se replace karein.

### Step 4: Android Cleartext Traffic Allow karein
Android by default HTTP (non-HTTPS) requests block karta hai. Chunke local
server HTTPS nahi (HTTP) hai, `android/app/src/main/AndroidManifest.xml` mein
`<application>` tag mein ye attribute add karein:
```xml
<application
    android:usesCleartextTraffic="true"
    ...>
```

### Step 5: Phone aur laptop same WiFi par hone chahiye
Mobile data se ye kaam nahi karega — dono ek hi WiFi network par hone zaroori hain.

### Step 6: App run karein
```
flutter run
```

## Important Notes for Viva

- Is baar koi cloud API key nahi chahiye — sab kuch offline chalta hai (pehli dafa
  model download ke ilawa)
- Body language ke "gestures" field ek simple heuristic hai (dedicated gesture
  model Hugging Face par easily available nahi tha) — ye transparently mention
  kiya gaya hai
- Agar laptop band ho ya WiFi change ho jaye, app kaam nahi karegi — is limitation
  ko sir ko bata dena chahiye agar poochein
