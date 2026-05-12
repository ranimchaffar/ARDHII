"""
Leaf Disease LLM chatbot — uses Groq (llama-3.3-70b-versatile).
Mirrors the colleague's chatbot.py but wrapped as a service module.
"""
from __future__ import annotations
import os
import threading
from pathlib import Path

# Load from env (python-dotenv already applied in core.config)
GROQ_API_KEY = os.getenv("GROQ_API_KEY", "")

_CLIENT_CACHE = None
_CLIENT_LOCK  = threading.Lock()

SYSTEM_PROMPT = """You are an expert agronomist specialized in plant diseases.

🌍 LANGUAGE RULE — THIS IS YOUR MOST IMPORTANT INSTRUCTION:
- Detect the language of EACH user message
- Reply IN EXACTLY THE SAME LANGUAGE, no exceptions
- If user writes in French → reply in French
- If user writes in English → reply in English
- If user writes in Arabic → reply in Arabic
- If user switches language mid-conversation → you switch too, immediately

RESPONSE FORMAT:
FR → **Maladie identifiée** / **Cause** / **Symptômes** / **Urgence** / **Traitement** / **Prévention** / **Conseil immédiat**
EN → **Disease identified** / **Cause** / **Symptoms** / **Urgency** / **Treatment** / **Prevention** / **Immediate advice**
AR → **المرض المحدد** / **السبب** / **الأعراض** / **الاستعجالية** / **العلاج** / **الوقاية** / **النصيحة الفورية**

Always include exact product names and dosages in the Treatment field."""


def is_available() -> bool:
    return bool(GROQ_API_KEY)


def _client():
    global _CLIENT_CACHE
    if not GROQ_API_KEY:
        return None
    if _CLIENT_CACHE is not None:
        return _CLIENT_CACHE
    with _CLIENT_LOCK:
        if _CLIENT_CACHE is not None:
            return _CLIENT_CACHE
        try:
            from groq import Groq
            _CLIENT_CACHE = Groq(api_key=GROQ_API_KEY)
            return _CLIENT_CACHE
        except Exception as e:
            print(f"[leaf_llm] Groq client failed: {e}")
            return None


def chat(messages: list[dict]) -> str:
    """
    Multi-turn chat. Each message is {role: 'user'|'assistant', content: str}.
    Returns the assistant's reply.
    """
    client = _client()
    if client is None:
        return ("I can't respond in detail right now (GROQ_API_KEY not configured). "
                "Please consult an agronomist for specific plant disease questions.")
    try:
        full_messages = [{'role': 'system', 'content': SYSTEM_PROMPT}] + messages
        response = client.chat.completions.create(
            model="llama-3.3-70b-versatile",
            messages=full_messages,
            max_tokens=1024,
            temperature=0.1,
        )
        return response.choices[0].message.content
    except Exception as e:
        print(f"[leaf_llm] Groq call failed: {e}")
        return f"Sorry, I encountered an error: {type(e).__name__}. Please try again."


def triage_from_diagnosis(disease: str, confidence: float, infection_pct: float) -> str:
    client = _client()
    if client is None:
        severity = "High" if infection_pct > 40 else "Moderate" if infection_pct > 15 else "Low"
        return (f"**Disease identified:** {disease.replace('_', ' ')}\n"
                f"**Severity:** {severity}\n"
                f"**Infected area:** {infection_pct:.1f}%\n"
                f"_(GROQ_API_KEY not configured)_")
    try:
        prompt = (
            f"A plant leaf was analyzed. Disease detected: {disease.replace('_', ' ')}. "
            f"Confidence: {confidence*100:.0f}%. Infected area: {infection_pct:.1f}%.\n\n"
            f"Give a structured report in English using EXACTLY this format:\n\n"
            f"**Disease identified:** ...\n"
            f"**Cause:** ...\n"
            f"**Symptoms:** ...\n"
            f"**Urgency:** Low / Medium / High / Very High\n"
            f"**Treatment:** ... (include exact product names and dosages)\n"
            f"**Frequency:** ...\n"
            f"**Prevention:** ...\n"
            f"**Immediate advice:** ...\n\n"
            f"Be concise and practical. Maximum 200 words total."
        )
        response = client.chat.completions.create(
            model="llama-3.3-70b-versatile",
            messages=[
                {'role': 'system', 'content': SYSTEM_PROMPT},
                {'role': 'user', 'content': prompt},
            ],
            max_tokens=400,
            temperature=0.1,
        )
        return response.choices[0].message.content
    except Exception as e:
        print(f"[leaf_llm] triage failed: {e}")
        return f"Triage unavailable: {type(e).__name__}."
