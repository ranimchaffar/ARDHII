"""
Pre-processing pipeline used at TRAINING time for the livestock ML bundle.

This file MUST stay importable at the same module path the original
training script used, because joblib pickles include the fully-qualified
class name. The shipped `ml_bundle.pkl` was trained against
`src.preprocessing.LeakFreePipeline` — we re-expose it here AND provide
a compatibility shim further down so the bundle deserialises cleanly.

At inference time we only call `.transform()` — we never re-fit.
"""
from __future__ import annotations
import sys
import types
import numpy as np
import pandas as pd
from sklearn.preprocessing import LabelEncoder
from sklearn.impute import SimpleImputer


# ── Column groups (single source of truth) ──────────────────────────
BINARY_COLS = [
    "Appetite Loss", "Vomiting", "Diarrhea", "Coughing",
    "Labored Breathing", "Lameness", "Skin Lesions",
    "Nasal Discharge", "Eye Discharge",
]
CAT_COLS = [
    "Animal Type", "Gender", "Symptom 1", "Symptom 2",
    "Symptom 3", "Symptom 4", "Duration",
]
NUM_COLS_RAW = ["Heart Rate", "Body Temperature", "Weight (kg)", "Age"]
TARGET = "Disease Prediction"

ENGINEERED_COLS = [
    "Temp_High", "Temp_Low", "HR_High", "HR_Low",
    "Weight_Age_ratio", "Temp_HR_interaction", "Symptom_Score",
]
FEATURE_COLS = BINARY_COLS + CAT_COLS + NUM_COLS_RAW + ENGINEERED_COLS


def add_engineered_features(df: pd.DataFrame) -> pd.DataFrame:
    """Row-wise feature engineering — safe pre- or post-split."""
    df = df.copy()
    df["Temp_High"] = (df["Body Temperature"] > 39.5).astype(int)
    df["Temp_Low"]  = (df["Body Temperature"] < 37.5).astype(int)
    df["HR_High"]   = (df["Heart Rate"] > 120).astype(int)
    df["HR_Low"]    = (df["Heart Rate"] < 60).astype(int)
    df["Weight_Age_ratio"]   = df["Weight (kg)"] / (df["Age"].fillna(1) + 1)
    df["Temp_HR_interaction"] = df["Body Temperature"] * df["Heart Rate"]
    df["Symptom_Score"]       = df[BINARY_COLS].sum(axis=1)
    return df


class LeakFreePipeline:
    """
    Wraps label encoding + numeric imputation in a fit/transform API.
    Fitted on training data only; reused at inference time.

    Attributes (populated at fit-time, restored from pickle):
        label_encoders : dict[str, LabelEncoder]
        target_encoder : LabelEncoder
        num_imputer    : SimpleImputer
        fitted         : bool
    """

    def __init__(self):
        self.label_encoders: dict[str, LabelEncoder] = {}
        self.target_encoder: LabelEncoder | None = None
        self.num_imputer: SimpleImputer | None = None
        self.fitted = False

    def fit(self, df_train: pd.DataFrame):
        for col in CAT_COLS:
            le = LabelEncoder()
            le.fit(df_train[col].astype(str))
            self.label_encoders[col] = le

        self.target_encoder = LabelEncoder()
        self.target_encoder.fit(df_train[TARGET].astype(str))

        self.num_imputer = SimpleImputer(strategy="median")
        self.num_imputer.fit(df_train[NUM_COLS_RAW])

        self.fitted = True
        return self

    def transform(self, df: pd.DataFrame) -> tuple[pd.DataFrame, np.ndarray | None]:
        if not self.fitted:
            raise RuntimeError("Pipeline not fitted. The pickled bundle must already be fitted.")

        df = df.copy()

        # Normalise binary cols (Yes/No → 1/0) if the caller passed strings
        for col in BINARY_COLS:
            if col not in df.columns:
                df[col] = 0
            elif not pd.api.types.is_numeric_dtype(df[col]):
                df[col] = (df[col].astype(str).str.lower().isin(["yes", "1", "true"])
                           ).astype(int)

        # Ensure all required cols exist
        for col in CAT_COLS:
            if col not in df.columns:
                df[col] = "None"
        for col in NUM_COLS_RAW:
            if col not in df.columns:
                df[col] = np.nan

        # Numeric imputation using TRAIN medians
        df[NUM_COLS_RAW] = self.num_imputer.transform(df[NUM_COLS_RAW])

        # Categorical encoding — gracefully handle unseen labels
        for col, le in self.label_encoders.items():
            known = set(le.classes_)
            df[col] = df[col].astype(str).map(
                lambda x: x if x in known else le.classes_[0]
            )
            df[col] = le.transform(df[col])

        # Engineered features after imputation
        df = add_engineered_features(df)

        if TARGET in df.columns:
            y = self.target_encoder.transform(df[TARGET].astype(str))
        else:
            y = None

        X = df[FEATURE_COLS]
        return X, y


# ── Backwards-compat shim ────────────────────────────────────────────
# The original `ml_bundle.pkl` was pickled with classes living at
# `src.preprocessing.LeakFreePipeline`. We re-export the same class under
# that path so joblib can deserialise without ImportError.
_shim_src = types.ModuleType("src")
_shim_pre = types.ModuleType("src.preprocessing")
_shim_pre.LeakFreePipeline   = LeakFreePipeline
_shim_pre.add_engineered_features = add_engineered_features
_shim_pre.BINARY_COLS        = BINARY_COLS
_shim_pre.CAT_COLS           = CAT_COLS
_shim_pre.NUM_COLS_RAW       = NUM_COLS_RAW
_shim_pre.ENGINEERED_COLS    = ENGINEERED_COLS
_shim_pre.FEATURE_COLS       = FEATURE_COLS
_shim_pre.TARGET             = TARGET
sys.modules.setdefault("src", _shim_src)
sys.modules["src.preprocessing"] = _shim_pre
