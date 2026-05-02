# Plugging in your trained models

After running `AgriSmart_Advanced.ipynb`, you will have four files:

```
rf_final.pkl
xgb_final.pkl
scaler_final.pkl
encoder_final.pkl
```

Copy them into:

```
ardhi/backend/models/saved/
```

That's it. The backend auto-detects them on startup and will use your real
trained model instead of the demo model.

## Verification

Start the backend and check the console output:

```
[ARDHI] Loading saved models...
[ARDHI] Ready. Crops: ['banana', 'blackgram', 'chickpea', ...]
```

Then hit the API docs at http://localhost:8000/docs to test a prediction.

## How the backend uses your models

The pipeline matches your notebook exactly:

```python
# 1. Scale input features
x_scaled = scaler_final.transform([[N, P, K, temp, humidity, ph, rainfall]])

# 2. Ensemble predict
rf_proba  = rf_final.predict_proba(x_scaled)[0]
xgb_proba = xgb_final.predict_proba(x_scaled)[0]
ensemble  = (rf_proba + xgb_proba) / 2

# 3. Decode label
crop = encoder_final.inverse_transform([np.argmax(ensemble)])[0]
```
