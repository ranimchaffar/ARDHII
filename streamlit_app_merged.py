import streamlit as st
import folium
from streamlit_folium import st_folium
import numpy as np
import joblib
import requests
import os
import json
import torch
import torch.nn as nn
from scipy.spatial import KDTree
from datetime import datetime

# ====================== PAGE CONFIG ======================
st.set_page_config(page_title="AgriSmart", layout="wide")
st.title("🌾 AgriSmart - Farm Segmentation & Recommendation")

# ====================== LOAD ENSEMBLE MODELS ======================
@st.cache_resource
def load_models():
    rf        = joblib.load("rf_final.pkl")
    xgb_model = joblib.load("xgb_final.pkl")
    scaler    = joblib.load("scaler_final.pkl")
    encoder   = joblib.load("encoder_final.pkl")
    return rf, xgb_model, scaler, encoder

rf, xgb_model, scaler, encoder = load_models()

def ensemble_predict(X):
    rf_proba  = rf.predict_proba(X)
    xgb_proba = xgb_model.predict_proba(X)
    return (rf_proba + xgb_proba) / 2

# ====================== SOIL MOISTURE HELPERS ======================
def fetch_smap_moisture(lat, lon):
    """
    Fetch real-time surface soil moisture from NASA SMAP via OpenMeteo.
    Returns volumetric soil moisture (0–1 scale) for depths 0–7cm and 7–28cm.
    Free — no API key required.
    """
    url = "https://api.open-meteo.com/v1/forecast"
    params = {
        "latitude":  lat,
        "longitude": lon,
        "hourly":    ["soil_moisture_0_to_7cm", "soil_moisture_7_to_28cm"],
        "timezone":  "Africa/Tunis",
        "past_days": 3,
        "forecast_days": 1
    }
    try:
        r = requests.get(url, params=params, timeout=10)
        r.raise_for_status()
        hourly = r.json()["hourly"]
        sm_surface = [v for v in hourly["soil_moisture_0_to_7cm"]  if v is not None]
        sm_deep    = [v for v in hourly["soil_moisture_7_to_28cm"] if v is not None]
        surface_pct = round(sm_surface[-1] * 100, 1) if sm_surface else None
        deep_pct    = round(sm_deep[-1]    * 100, 1) if sm_deep    else None
        return {
            "surface_pct": surface_pct,
            "deep_pct":    deep_pct,
            "surface_raw": sm_surface[-1] if sm_surface else None,
            "deep_raw":    sm_deep[-1]    if sm_deep    else None,
            "source": "NASA SMAP via OpenMeteo",
            "status": "live"
        }
    except Exception as e:
        return {
            "surface_pct": 38.0,
            "deep_pct":    42.0,
            "surface_raw": 0.38,
            "deep_raw":    0.42,
            "source": "fallback (API unavailable)",
            "status": "fallback"
        }

def moisture_status(pct):
    """Return status label and colour for a soil moisture percentage."""
    if pct is None:  return "Unknown",                      "gray"
    if pct < 20:     return "Dry — irrigation needed",      "#E65100"
    elif pct < 35:   return "Low — monitor closely",        "#FBC02D"
    elif pct < 55:   return "Optimal",                      "#2E7D32"
    elif pct < 70:   return "High — reduce irrigation",     "#1565C0"
    else:            return "Waterlogged — drainage needed", "#6A1B9A"

def moisture_to_rainfall_estimate(surface_raw):
    """
    Convert volumetric soil moisture (0–1) to an approximate rainfall
    equivalent (mm). Used as input to the crop recommendation model.
    """
    if surface_raw is None:
        return 78.0
    return round(surface_raw * 250, 1)

# ====================== NDVI LSTM MODEL ======================
BASE_DIR     = os.path.dirname(os.path.abspath(__file__))
REGISTRY_DIR = os.path.join(BASE_DIR, "model_registry")
INDEX_FILE   = os.path.join(REGISTRY_DIR, "index.json")
SEQ_LEN      = 32  # must match training

class NDVIForecastLSTM(nn.Module):
    def __init__(self, hidden=128, layers=2, dropout=0.2):
        super().__init__()
        self.hidden = hidden
        self.layers = layers
        self.lstm = nn.LSTM(
            input_size=1,
            hidden_size=hidden,
            num_layers=layers,
            batch_first=True,
            dropout=dropout if layers > 1 else 0
        )
        self.head = nn.Sequential(
            nn.Dropout(dropout),
            nn.Linear(hidden, 64),
            nn.ReLU(),
            nn.Linear(64, 1)
        )

    def forward(self, x):
        h0 = torch.zeros(self.layers, x.size(0), self.hidden)
        c0 = torch.zeros(self.layers, x.size(0), self.hidden)
        out, _ = self.lstm(x, (h0, c0))
        return self.head(out[:, -1, :]).squeeze(1)

@st.cache_resource
def load_ndvi_registry():
    try:
        if not os.path.exists(INDEX_FILE):
            st.warning(f"NDVI index not found at: {INDEX_FILE}")
            return None, None
        with open(INDEX_FILE, "r", encoding="utf-8") as f:
            index = json.load(f)
        coords = np.array([[p["lat"], p["lon"]] for p in index["points"]])
        tree   = KDTree(coords)
        return index, tree
    except Exception as e:
        st.warning(f"NDVI registry load error: {e}")
        return None, None

@st.cache_data
def load_ndvi_model(model_file):
    try:
        path       = os.path.join(REGISTRY_DIR, model_file)
        torch.serialization.add_safe_globals([__import__('sklearn.preprocessing', fromlist=['MinMaxScaler']).MinMaxScaler])
        checkpoint = torch.load(path, map_location="cpu", weights_only=False)  # ← FIXED
        cfg        = checkpoint["config"]
        
        model = NDVIForecastLSTM(
            hidden=cfg["hidden"],
            layers=cfg["layers"],
            dropout=cfg["dropout"]
        )
        model.load_state_dict(checkpoint["model_state_dict"])
        model.eval()
        return model, checkpoint
    except Exception as e:
        st.warning(f"NDVI model load error ({model_file}): {e}")
        return None, None

ndvi_index, ndvi_tree = load_ndvi_registry()

def get_ndvi(lat, lon):
    if ndvi_index is None or ndvi_tree is None:
        return None
    dist, idx  = ndvi_tree.query([lat, lon])
    point      = ndvi_index["points"][idx]
    ndvi       = point.get("last_ndvi", 0.30)
    model, checkpoint = load_ndvi_model(point["model_file"])
    if model is not None and checkpoint is not None:
        try:
            if "series" in checkpoint:
                series = list(checkpoint["series"][-SEQ_LEN:])
                if len(series) < SEQ_LEN:
                    series = [0.2] * (SEQ_LEN - len(series)) + series
                x = torch.tensor(series, dtype=torch.float32).view(1, SEQ_LEN, 1)
                with torch.no_grad():
                    ndvi = model(x).item()
        except Exception as e:
            st.warning(f"NDVI inference error: {e}")
    return max(0.0, min(1.0, ndvi)), point, round(dist * 111, 1)

# ====================== SESSION STATE ======================
if "bbox"           not in st.session_state: st.session_state.bbox           = None
if "show_segmented" not in st.session_state: st.session_state.show_segmented = False
if "moisture_data"  not in st.session_state: st.session_state.moisture_data  = None

# ====================== SATELLITE MAP ======================
st.subheader("1. Draw rectangle on your farm (Satellite View)")

m = folium.Map(
    location=[34.0, 9.5],
    zoom_start=9,
    tiles="https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
    attr="Esri Satellite"
)
folium.plugins.Draw(export=True, draw_options={"rectangle": True}).add_to(m)
map_data = st_folium(m, width=1200, height=550, returned_objects=["all_drawings"])

if map_data and map_data.get("all_drawings"):
    drawing = map_data["all_drawings"][0]
    if drawing["geometry"]["type"] == "Polygon":
        coords = drawing["geometry"]["coordinates"][0]
        lons   = [p[0] for p in coords]
        lats   = [p[1] for p in coords]
        st.session_state.bbox = {
            "north":      max(lats),
            "south":      min(lats),
            "east":       max(lons),
            "west":       min(lons),
            "center_lat": (max(lats) + min(lats)) / 2,
            "center_lon": (max(lons) + min(lons)) / 2
        }
        st.success("✅ Area selected")

if st.button("🔄 Reset Map"):
    st.session_state.bbox           = None
    st.session_state.show_segmented = False
    st.session_state.moisture_data  = None
    st.rerun()

# ====================== SOIL MOISTURE SENSOR PANEL ======================
st.subheader("2. Soil Moisture Sensor (SMAP Satellite)")

col_sm1, col_sm2 = st.columns([2, 1])
with col_sm1:
    st.markdown(
        "Soil moisture is fetched live from **NASA SMAP** via OpenMeteo for your selected area. "
        "It is automatically used to improve the crop recommendation. "
        "You can also override it with your own field sensor readings below."
    )
    sensor_mode = st.radio(
        "Soil moisture source",
        options=["Use satellite data (automatic)", "Enter my own sensor readings"],
        horizontal=True
    )
with col_sm2:
    if st.button("📡 Fetch Soil Moisture Now"):
        if st.session_state.bbox:
            with st.spinner("Fetching SMAP data..."):
                lat = st.session_state.bbox["center_lat"]
                lon = st.session_state.bbox["center_lon"]
                st.session_state.moisture_data = fetch_smap_moisture(lat, lon)
            st.success("Soil moisture updated!")
        else:
            st.warning("Draw your farm area first, then fetch moisture.")

manual_surface = None
manual_deep    = None
if sensor_mode == "Enter my own sensor readings":
    st.markdown("**Enter your IoT / lab sensor values:**")
    c1, c2 = st.columns(2)
    with c1:
        manual_surface = st.number_input(
            "Surface moisture 0–7cm (%)", min_value=0.0, max_value=100.0,
            value=38.0, step=0.5,
            help="Volumetric water content at root surface depth"
        )
    with c2:
        manual_deep = st.number_input(
            "Deep moisture 7–28cm (%)", min_value=0.0, max_value=100.0,
            value=42.0, step=0.5,
            help="Volumetric water content at deeper root zone"
        )

if st.session_state.moisture_data or sensor_mode == "Enter my own sensor readings":
    if sensor_mode == "Enter my own sensor readings":
        display_surface = manual_surface
        display_deep    = manual_deep
        source_label    = "Manual sensor input"
    else:
        md              = st.session_state.moisture_data
        display_surface = md["surface_pct"] if md else None
        display_deep    = md["deep_pct"]    if md else None
        source_label    = md["source"]      if md else "Not fetched yet"

    if display_surface is not None:
        st.markdown("---")
        mc1, mc2, mc3, mc4 = st.columns(4)
        surf_label, surf_color = moisture_status(display_surface)
        deep_label, deep_color = moisture_status(display_deep)
        with mc1:
            st.metric("Surface moisture (0–7cm)", f"{display_surface}%")
        with mc2:
            st.markdown(
                f"<div style='padding:10px;background:{surf_color}22;"
                f"border-left:4px solid {surf_color};"
                f"border-radius:4px;font-size:13px;color:{surf_color}'>"
                f"<b>{surf_label}</b></div>", unsafe_allow_html=True
            )
        with mc3:
            st.metric("Deep moisture (7–28cm)", f"{display_deep}%")
        with mc4:
            st.markdown(
                f"<div style='padding:10px;background:{deep_color}22;"
                f"border-left:4px solid {deep_color};"
                f"border-radius:4px;font-size:13px;color:{deep_color}'>"
                f"<b>{deep_label}</b></div>", unsafe_allow_html=True
            )
        st.caption(f"Data source: {source_label}")

        st.markdown("**Soil moisture profile**")
        bar_col1, bar_col2 = st.columns(2)
        with bar_col1:
            st.markdown(f"Surface (0–7cm): **{display_surface}%**")
            st.progress(min(display_surface / 100, 1.0))
        with bar_col2:
            st.markdown(f"Deep (7–28cm): **{display_deep}%**")
            st.progress(min(display_deep / 100, 1.0))

        if display_surface < 20:
            st.error(
                "⚠️ Critical: Surface soil is very dry. "
                "Irrigate immediately — crops risk water stress within 24 hours."
            )
        elif display_surface < 35:
            st.warning(
                "⚡ Attention: Moisture is below optimal. "
                "Consider irrigation in the next 1–2 days."
            )
        elif display_surface > 65:
            st.warning(
                "💧 High moisture detected. "
                "Avoid irrigation — waterlogging can damage roots."
            )
        else:
            st.success("✅ Soil moisture is in the optimal range. No irrigation needed right now.")

# ====================== PREFERRED PLANTS ======================
st.subheader("3. Preferred plants (optional - multiple allowed)")
all_crops      = list(encoder.classes_)
preferred_crops = st.multiselect("Select your preferred crops", options=all_crops, default=[])

# ====================== SEGMENT SETTINGS ======================
st.subheader("4. Number of segments")
num_segments = st.slider("How many segments do you want?", 2, 6, 3)

st.subheader("5. Set NPK for each segment")
npk_list = []
for i in range(num_segments):
    st.write(f"**Segment {i + 1}**")
    col1, col2, col3 = st.columns(3)
    with col1: n = st.slider("N", 0, 140, 78, key=f"n_{i}")
    with col2: p = st.slider("P", 0, 145, 48, key=f"p_{i}")
    with col3: k = st.slider("K", 0, 205, 20, key=f"k_{i}")
    npk_list.append((n, p, k))

# ====================== NDVI AI SECTION ======================
st.markdown("---")
st.subheader("6. 🌿 NDVI Vegetation AI Recommendation")

if ndvi_index is None:
    st.warning("⚠️ NDVI model registry not found. Make sure model_registry/index.json exists next to this file.")
elif st.session_state.bbox is None:
    st.info("📍 Draw your farm area on the map above to activate the NDVI AI recommendation.")
else:
    lat = st.session_state.bbox["center_lat"]
    lon = st.session_state.bbox["center_lon"]

    result = get_ndvi(lat, lon)

    if result is None:
        st.warning("NDVI data unavailable for this location.")
    else:
        ndvi, point, dist_km = result

        # ── Info row ──────────────────────────────────────────────
        info_col1, info_col2, info_col3 = st.columns(3)
        with info_col1:
            st.metric("Predicted NDVI", f"{ndvi:.3f}")
        with info_col2:
            st.metric("Nearest Grid Point", f"({point['lat']}, {point['lon']})")
        with info_col3:
            st.metric("Distance to Grid Point", f"{dist_km} km")

        # ── NDVI status & recommendation ─────────────────────────
        if ndvi < 0.10:
            color  = "#E53935"
            icon   = "🔴"
            status = "Critical Vegetation Stress"
            actions = [
                "🚿 Irrigate immediately — severe water deficit detected.",
                "🧪 Apply nitrogen fertilizer (120 kg/ha) to stimulate recovery.",
                "🌾 Switch to drought-resistant crops (sorghum, barley, olive).",
                "📡 Re-check NDVI in 16 days to assess recovery.",
            ]
        elif ndvi < 0.25:
            color  = "#FB8C00"
            icon   = "🟠"
            status = "Low Vegetation — Intervention Needed"
            actions = [
                "💧 Increase irrigation frequency — soil moisture is below optimal.",
                "🔍 Inspect crops for pest or weed pressure reducing growth.",
                "🌿 Apply 80 kg/ha balanced NPK fertilizer.",
                "📋 Consider a soil health audit for this zone.",
            ]
        elif ndvi < 0.45:
            color  = "#FDD835"
            icon   = "🟡"
            status = "Good Vegetation — Standard Management"
            actions = [
                "💧 Maintain standard irrigation schedule for your crop type.",
                "🌿 Apply 40 kg/ha maintenance fertilizer.",
                "🔍 Monitor for mid-season disease or insect pressure.",
                "📊 Yield expected near regional average.",
            ]
        else:
            color  = "#43A047"
            icon   = "🟢"
            status = "Excellent Vegetation Health"
            actions = [
                "✅ Continue current irrigation and fertilization plan.",
                "📦 Plan harvest logistics — above-average yields expected.",
                "💡 Reduce fertilizer slightly (20 kg/ha) to avoid over-application.",
                "🌍 Good season to trial a high-value crop variety.",
            ]

        actions_html = "".join(
            f"<li style='margin:5px 0;font-size:13px'>{a}</li>" for a in actions
        )
        st.markdown(
            f"<div style='padding:16px 20px;border-radius:8px;"
            f"background:{color}12;border-left:5px solid {color};margin-top:12px'>"
            f"<div style='font-size:16px;font-weight:bold;color:{color}'>"
            f"{icon} {status}</div>"
            f"<div style='font-size:12px;color:#888;margin:4px 0 10px 0'>"
            f"NDVI = {ndvi:.3f} | Grid point ({point['lat']}, {point['lon']}) "
            f"| {dist_km} km away</div>"
            f"<ul style='margin:0;padding-left:20px'>{actions_html}</ul>"
            f"</div>",
            unsafe_allow_html=True
        )

# ====================== ANALYZE BUTTON ======================
st.markdown("---")
if st.button("🚀 Show Segmented Farm & Recommendations", type="primary"):
    if st.session_state.bbox is None:
        st.error("Please draw your farm area first!")
    else:
        if (sensor_mode == "Use satellite data (automatic)"
                and st.session_state.moisture_data is None
                and st.session_state.bbox is not None):
            with st.spinner("Fetching soil moisture..."):
                lat = st.session_state.bbox["center_lat"]
                lon = st.session_state.bbox["center_lon"]
                st.session_state.moisture_data = fetch_smap_moisture(lat, lon)
        st.session_state.show_segmented = True
        st.rerun()

# ====================== SHOW SEGMENTED VIEW ======================
if st.session_state.show_segmented and st.session_state.bbox:
    bbox = st.session_state.bbox
    lat  = bbox["center_lat"]
    lon  = bbox["center_lon"]

    try:
        url = (
            f"https://api.open-meteo.com/v1/forecast"
            f"?latitude={lat}&longitude={lon}"
            f"&current=temperature_2m,relative_humidity_2m,precipitation"
            f"&timezone=Africa/Tunis"
        )
        data     = requests.get(url, timeout=10).json()["current"]
        temp     = data["temperature_2m"]
        humidity = data["relative_humidity_2m"]
        rainfall = data["precipitation"] * 8
    except:
        temp, humidity, rainfall = 23.5, 62, 78

    if sensor_mode == "Enter my own sensor readings" and manual_surface is not None:
        moisture_raw   = manual_surface / 100
        moisture_label = f"{manual_surface}% (manual sensor)"
    elif st.session_state.moisture_data:
        md             = st.session_state.moisture_data
        moisture_raw   = md["surface_raw"] if md["surface_raw"] else 0.38
        moisture_label = f"{md['surface_pct']}% (SMAP satellite)"
    else:
        moisture_raw   = 0.38
        moisture_label = "38% (default)"

    rainfall_from_moisture = moisture_to_rainfall_estimate(moisture_raw)
    rainfall_blended       = round((rainfall + rainfall_from_moisture) / 2, 1)
    ph = 6.5 if lat > 36.0 else 7.0 if lat > 34.0 else 7.8

    st.info(
        f"🌤️ Weather: {temp}°C | {humidity}% humidity | Rain ~{rainfall_blended:.1f}mm "
        f"| pH: {ph} | Soil moisture: {moisture_label}"
    )

    # ── Segmented map ────────────────────────────────────────
    st.subheader("Your Farm with Colored Segments")
    seg_map = folium.Map(
        location=[lat, lon], zoom_start=14,
        tiles="https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
        attr="Esri Satellite"
    )
    folium.Rectangle(
        bounds=[[bbox["south"], bbox["west"]], [bbox["north"], bbox["east"]]],
        color="blue", weight=5, fill=True, fill_opacity=0.15,
        popup="Your Selected Farm"
    ).add_to(seg_map)

    height         = bbox["north"] - bbox["south"]
    segment_height = height / num_segments
    colors         = ["#2E7D32", "#FBC02D", "#E65100"]

    for i in range(num_segments):
        seg_south   = bbox["north"] - (i + 1) * segment_height
        seg_north   = bbox["north"] - i * segment_height
        color       = colors[i % 3]
        np.random.seed(i)
        seg_moisture = round(moisture_raw * 100 + np.random.uniform(-3, 3), 1)
        seg_moisture = max(0, min(100, seg_moisture))
        folium.Rectangle(
            bounds=[[seg_south, bbox["west"]], [seg_north, bbox["east"]]],
            color=color, weight=3, fill=True, fill_opacity=0.45,
            popup=folium.Popup(
                f"<b>Segment {i+1}</b><br>"
                f"Soil moisture: {seg_moisture}%<br>"
                f"Color zone: {color}", max_width=200
            )
        ).add_to(seg_map)

    legend_html = """
    <div style='position:relative;bottom:30px;left:10px;background:white;
    padding:8px 12px;border-radius:6px;font-size:12px;border:1px solid #ccc;z-index:9999'>
    <b>Soil Moisture</b><br>
    <span style='color:#E65100'>&#9632;</span> &lt;20% Dry<br>
    <span style='color:#FBC02D'>&#9632;</span> 20–35% Low<br>
    <span style='color:#2E7D32'>&#9632;</span> 35–55% Optimal<br>
    <span style='color:#1565C0'>&#9632;</span> &gt;55% High
    </div>
    """
    seg_map.get_root().html.add_child(folium.Element(legend_html))
    st_folium(seg_map, width=1200, height=550)

    # ── Crop recommendations ─────────────────────────────────
    st.subheader("Recommended Crop for Each Segment")
    cols = st.columns(num_segments)

    for i in range(num_segments):
        N, P, K = npk_list[i]
        np.random.seed(i)
        seg_moisture_raw = moisture_raw + np.random.uniform(-0.05, 0.05)
        seg_moisture_raw = max(0.0, min(1.0, seg_moisture_raw))
        seg_rainfall     = round((rainfall + moisture_to_rainfall_estimate(seg_moisture_raw)) / 2, 1)

        features = np.array([[N, P, K, temp, humidity, ph, seg_rainfall]])
        scaled   = scaler.transform(features)
        proba    = ensemble_predict(scaled)[0]

        if preferred_crops:
            preferred_idx = [list(encoder.classes_).index(c) for c in preferred_crops]
            mask          = np.zeros(len(proba), dtype=bool)
            mask[preferred_idx] = True
            filtered_proba = np.where(mask, proba, -np.inf)
            best_idx       = np.argmax(filtered_proba)
        else:
            best_idx = np.argmax(proba)

        best_crop     = encoder.inverse_transform([best_idx])[0]
        best_conf     = round(proba[best_idx] * 100, 1)
        seg_moist_pct = round(seg_moisture_raw * 100, 1)
        moist_lbl, moist_clr = moisture_status(seg_moist_pct)

        with cols[i]:
            st.markdown(f"**Segment {i + 1}**")
            st.metric(label="Recommended Crop", value=best_crop, delta=f"{best_conf}% confidence")
            st.progress(best_conf / 100)
            st.markdown(
                f"<div style='margin-top:8px;padding:8px 10px;"
                f"background:{moist_clr}18;border-left:3px solid {moist_clr};"
                f"border-radius:4px;font-size:12px'>"
                f"<b>Moisture:</b> {seg_moist_pct}%<br>"
                f"<span style='color:{moist_clr}'>{moist_lbl}</span>"
                f"</div>",
                unsafe_allow_html=True
            )

# ====================== SOIL MOISTURE HISTORY CHART ======================
if st.session_state.bbox and st.session_state.moisture_data:
    with st.expander("📈 View 3-day soil moisture trend"):
        st.markdown(
            "Soil moisture readings from the past 3 days for your selected area "
            "(NASA SMAP via OpenMeteo)."
        )
        try:
            lat = st.session_state.bbox["center_lat"]
            lon = st.session_state.bbox["center_lon"]
            url = "https://api.open-meteo.com/v1/forecast"
            params = {
                "latitude":  lat, "longitude": lon,
                "hourly":    ["soil_moisture_0_to_7cm", "soil_moisture_7_to_28cm"],
                "timezone":  "Africa/Tunis",
                "past_days": 3, "forecast_days": 1
            }
            r       = requests.get(url, params=params, timeout=10)
            r.raise_for_status()
            hourly  = r.json()["hourly"]
            times   = hourly["time"]
            surface = [v * 100 if v else None for v in hourly["soil_moisture_0_to_7cm"]]
            deep    = [v * 100 if v else None for v in hourly["soil_moisture_7_to_28cm"]]

            import pandas as pd
            chart_df = pd.DataFrame({
                "Time":              times,
                "Surface (0-7cm) %": surface,
                "Deep (7-28cm) %":   deep
            }).set_index("Time")
            st.line_chart(chart_df)
            st.caption("Source: OpenMeteo / NASA SMAP L4")
        except Exception as e:
            st.warning(f"Could not load trend data: {e}")

st.caption("AgriSmart • Satellite Segmentation • SMAP Soil Moisture • Ensemble RF+XGBoost • NDVI AI")
