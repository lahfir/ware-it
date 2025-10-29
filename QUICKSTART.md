# Quick Start Guide

Get up and running in 5 minutes!

## Prerequisites

- macOS 13.0 or later
- Python 3.8 or later
- Xcode 15.0 or later
- OpenAI API key ([Get one here](https://platform.openai.com/api-keys))

## Step 1: Backend Setup (2 minutes)

```bash
# Navigate to the project
cd /Users/lahfir/Documents/Projects/ware-it/backend

# Install dependencies
pip3 install -r requirements.txt

# Create environment file
echo 'OPENAI_API_KEY=sk-your-key-here' > .env

# Start the server
python3 main.py
```

You should see:

```
INFO:     Uvicorn running on http://0.0.0.0:8000
```

**Keep this terminal window open!**

## Step 2: Frontend Setup (2 minutes)

```bash
# Open Xcode project (from project root)
cd /Users/lahfir/Documents/Projects/ware-it
open ware-it/ware-it.xcodeproj
```

In Xcode:

1. Wait for indexing to complete
2. Select your development team in "Signing & Capabilities"
3. Press `⌘R` to build and run

**Allow microphone access when prompted!**

## Step 3: First Conversation (1 minute)

1. The floating window appears in the top-center of your screen
2. Click the blue microphone button
3. Say: "Hello, how are you today?"
4. Click the red stop button
5. Watch the magic happen:
   - Your speech is transcribed
   - AI generates a response
   - Voice response plays automatically

## Troubleshooting

### Backend won't start

```bash
# Create a virtual environment first
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
python main.py
```

### "OpenAI API key not found"

```bash
# Edit the .env file
nano backend/.env

# Add your key:
OPENAI_API_KEY=sk-your-actual-key-here

# Save: Ctrl+O, Enter, Ctrl+X
```

### Microphone not working

1. Go to **System Settings** → **Privacy & Security** → **Microphone**
2. Enable "ware-it"
3. Restart the app

### Cannot connect to backend

- Verify backend is running (check terminal)
- URL should be: `ws://localhost:8000/ws/audio-stream`
- Check firewall settings

## Next Steps

- Read [README.md](README.md) for detailed information
- Check [FEATURES.md](FEATURES.md) for complete feature list
- See [SETUP.md](SETUP.md) for advanced configuration

## Tips

- **Speak clearly**: Pause briefly before stopping recording
- **Internet required**: All AI processing happens in the cloud
- **Stay on top**: Window floats above all other apps
- **Reset conversation**: Click the refresh button (top-right)
- **Move window**: Click and drag anywhere on the window

## Default Costs (OpenAI)

Approximate costs per interaction:

- Whisper (transcription): ~$0.006 per minute
- GPT-4 (response): ~$0.03-0.06 per response
- TTS (speech): ~$0.015 per response

Average full interaction: **~$0.05-0.10**

## What's Happening Under the Hood?

```
You speak → Mic captures → Audio streams to backend →
Whisper transcribes → GPT-4 responds → TTS converts →
Audio streams back → Plays in app
```

All in ~2-3 seconds! ⚡️
