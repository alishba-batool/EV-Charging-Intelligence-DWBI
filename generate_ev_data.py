#!/usr/bin/env python3
"""
EV Charging Intelligence - SYNTHETIC data generator (DWBI project, Member A)

*** ALL DATA PRODUCED HERE IS FICTIONAL / SYNTHETIC ***

Usage:
    pip install pandas numpy
    python generate_ev_data.py --out ev_data

Creates two folders under --out:
    prototype/  4 stations, 20 chargers, Dec-Jan (~2k sessions)   -> use FIRST
    full/       14 stations, 50 chargers, 12 months (~30k sessions) -> scale-up

Each folder contains:
    stations.csv, chargers.csv, tariff.csv, charger_availability.csv,
    charging_sessions.csv          (CLEAN - load into the constrained source DB)
    charging_sessions_dirty.csv    (same data + planted errors R01-R05 -> staging)
    planted_error_log.csv          (how many of each code were planted)
    planted_error_detail.csv       (answer key: exactly which rows were corrupted)
"""
import argparse
import os
from datetime import datetime, date, timedelta

import numpy as np
import pandas as pd

# --------------------------------------------------------------------------
# 1. NETWORK DESIGN (assumptions A1-A10)
# --------------------------------------------------------------------------
# id, name, city, area, address, n_AC, n_DC, DC kW, popularity factor
STATIONS = [
    (1,  "Blue Area Hub",         "Islamabad",  "Blue Area",      "Plot 12, Main Avenue, Blue Area",        3, 2, 60, 1.30),
    (2,  "F-7 Markaz Point",      "Islamabad",  "F-7",            "Plot 4, Markaz Road, F-7",               3, 2, 60, 1.20),
    (3,  "F-10 Charge Stop",      "Islamabad",  "F-10",           "Plot 9, Markaz Road, F-10",              3, 2, 60, 1.25),
    (4,  "G-9 Express",           "Islamabad",  "G-9",            "Plot 21, Service Road, G-9",             2, 1, 45, 0.90),
    (5,  "G-11 Plaza",            "Islamabad",  "G-11",           "Plot 7, Markaz Road, G-11",              2, 1, 45, 0.85),
    (6,  "I-8 Quick Charge",      "Islamabad",  "I-8",            "Plot 3, Markaz Road, I-8",               1, 1, 30, 0.70),
    (7,  "E-11 Station",          "Islamabad",  "E-11",           "Plot 15, Service Road, E-11",            1, 1, 30, 0.75),
    (8,  "DHA Phase 2 Hub",       "Islamabad",  "DHA-2",          "Plot 30, Main Boulevard, DHA Phase 2",   3, 2, 60, 1.10),
    (9,  "Saddar Central",        "Rawalpindi", "Saddar",         "Plot 18, Bank Road, Saddar",             3, 2, 60, 1.15),
    (10, "Bahria Ph-4 Station",   "Rawalpindi", "Bahria Town",    "Plot 5, Commercial Zone, Bahria Ph-4",   3, 2, 60, 1.20),
    (11, "Commercial Market Stop","Rawalpindi", "Commercial Mkt", "Plot 11, Commercial Market Road",        2, 1, 45, 0.95),
    (12, "Chaklala Charge",       "Rawalpindi", "Chaklala III",   "Plot 8, Scheme III Main Road",           2, 1, 45, 0.80),
    (13, "Satellite Town Point",  "Rawalpindi", "Satellite Town", "Plot 2, Block B, Satellite Town",        1, 1, 30, 0.75),
    (14, "Gulzar-e-Quaid Hub",    "Rawalpindi", "Gulzar-e-Quaid", "Plot 6, Main Road, Gulzar-e-Quaid",      1, 1, 30, 0.70),
]
PROTOTYPE_STATIONS = [1, 3, 9, 10]
MAINTENANCE_STATIONS = [3, 6, 9, 12]     # last AC charger of these is 'Maintenance'
MAINT_DAYS = 14                          # ...and has 0 available minutes in the last 14 days

# Tariff (PKR per kWh). Revision on 2026-01-01 so "latest rate <= session date" logic is exercised.
TARIFF = [
    (1, "AC", 50.0, "2025-12-01"),
    (2, "DC", 75.0, "2025-12-01"),
    (3, "AC", 55.0, "2026-01-01"),
    (4, "DC", 80.0, "2026-01-01"),
]

PROTO_RANGE = (date(2025, 12, 1), date(2026, 1, 31))    # 62 days
FULL_RANGE = (date(2025, 12, 1), date(2026, 11, 30))    # 365 days

# Hourly arrival weights (hour 0..23). Evening peak 17-21 on both; weekend is flatter/later.
WEEKDAY_W = np.array([0.5, 0.3, 0.2, 0.2, 0.3, 0.6, 1.2, 2.5, 4.0, 4.5, 4.0, 3.5,
                      3.8, 3.8, 3.5, 3.8, 5.0, 7.5, 9.0, 9.5, 8.0, 5.5, 3.0, 1.5])
WEEKEND_W = np.array([1.0, 0.6, 0.4, 0.3, 0.3, 0.4, 0.8, 1.5, 2.5, 3.5, 4.5, 5.5,
                      6.0, 6.0, 5.5, 5.5, 6.5, 8.0, 9.0, 9.5, 9.0, 7.0, 4.5, 2.5])
WEEKDAY_P = WEEKDAY_W / WEEKDAY_W.sum()
WEEKEND_P = WEEKEND_W / WEEKEND_W.sum()

BASE_RATE = {"AC": 1.3, "DC": 2.2}       # mean sessions per charger per day
WEEKEND_BOOST = 1.15
GROWTH = 0.12                            # demand grows ~12% over the period
STATUS_P = {"Completed": 0.92, "Interrupted": 0.06, "Failed": 0.02}
DOWNTIME_PROB = 0.02                     # share of charger-days with a partial outage

REJECT_DESC = {
    "R01": "End time before start time",
    "R02": "Energy <= 0 (zero or negative)",
    "R03": "Missing required value",
    "R04": "Duplicate SessionID",
    "R05": "Orphan ChargerID (charger does not exist)",
}


# --------------------------------------------------------------------------
# 2. BUILD STATIONS / CHARGERS
# --------------------------------------------------------------------------
def build_network():
    st_rows, ch_rows, ch_id = [], [], 1
    for sid, name, city, area, addr, n_ac, n_dc, dc_kw, _pop in STATIONS:
        st_rows.append((sid, name, city, area, addr))
        ac_ids = []
        for _ in range(n_ac):
            ch_rows.append([ch_id, sid, "AC", 7.0, "Active"])
            ac_ids.append(ch_id)
            ch_id += 1
        for _ in range(n_dc):
            ch_rows.append([ch_id, sid, "DC", float(dc_kw), "Active"])
            ch_id += 1
        if sid in MAINTENANCE_STATIONS:
            for row in ch_rows:
                if row[0] == ac_ids[-1]:
                    row[4] = "Maintenance"
    stations = pd.DataFrame(st_rows, columns=["StationID", "StationName", "City", "Area", "Address"])
    chargers = pd.DataFrame(ch_rows, columns=["ChargerID", "StationID", "ChargerType", "PowerKW", "Status"])
    return stations, chargers


# --------------------------------------------------------------------------
# 3. AVAILABILITY + SESSIONS
# --------------------------------------------------------------------------
def generate(chargers, start, end, seed):
    rng = np.random.default_rng(seed)
    days = [start + timedelta(days=i) for i in range((end - start).days + 1)]
    n_days = len(days)
    pop = {s[0]: s[8] for s in STATIONS}

    avail_rows, sessions = [], []
    for ch in chargers.itertuples(index=False):
        prev_end = None
        for d_idx, d in enumerate(days):
            d0 = datetime(d.year, d.month, d.day)
            # ---- availability (one row per charger per day)
            block = None
            minutes = 1440
            if ch.Status == "Maintenance" and d_idx >= n_days - MAINT_DAYS:
                minutes = 0
            elif rng.random() < DOWNTIME_PROB:
                length = int(rng.integers(60, 481))
                b_start = int(rng.integers(0, 1440 - length))
                block = (d0 + timedelta(minutes=b_start), d0 + timedelta(minutes=b_start + length))
                minutes = 1440 - length
            avail_rows.append((ch.ChargerID, d.isoformat(), minutes))
            if minutes == 0:
                continue

            # ---- sessions for this charger-day
            weekend = d.weekday() >= 5
            lam = (BASE_RATE[ch.ChargerType] * pop[ch.StationID]
                   * (WEEKEND_BOOST if weekend else 1.0)
                   * (1 + GROWTH * d_idx / max(n_days - 1, 1)))
            n = rng.poisson(lam)
            if n == 0:
                continue
            hours = rng.choice(24, size=n, p=WEEKEND_P if weekend else WEEKDAY_P)
            mins = rng.integers(0, 60, size=n)
            starts = sorted(d0 + timedelta(hours=int(h), minutes=int(m)) for h, m in zip(hours, mins))

            for s in starts:
                if prev_end is not None and s < prev_end + timedelta(minutes=2):
                    s = prev_end + timedelta(minutes=int(rng.integers(2, 8)))
                if s.date() != d:                       # pushed into next day -> drop
                    continue
                status = rng.choice(list(STATUS_P), p=list(STATUS_P.values()))
                if ch.ChargerType == "AC":
                    dur = int(np.clip(rng.lognormal(np.log(140), 0.40), 45, 420))
                    eff = rng.uniform(0.80, 0.95)
                else:
                    dur = int(np.clip(rng.lognormal(np.log(38), 0.35), 15, 90))
                    eff = rng.uniform(0.50, 0.85)
                if status == "Interrupted":
                    dur = max(5, int(dur * rng.uniform(0.2, 0.6)))
                if status == "Failed":
                    dur = int(rng.integers(3, 11))
                    energy = rng.uniform(0.3, 2.0)
                else:
                    energy = min(ch.PowerKW * dur / 60 * eff, rng.uniform(25, 75))   # capped
                energy = round(max(energy, 0.3), 2)
                e = s + timedelta(minutes=dur)
                if block and s < block[1] and e > block[0]:      # clashes with outage -> drop
                    continue
                sessions.append((int(ch.ChargerID), s, e, energy, status))
                prev_end = e

    avail = pd.DataFrame(avail_rows, columns=["ChargerID", "AvailDate", "AvailableMinutes"])
    sess = pd.DataFrame(sessions, columns=["ChargerID", "StartTime", "EndTime", "EnergyKWh", "SessionStatus"])
    sess = sess.sort_values(["StartTime", "ChargerID"]).reset_index(drop=True)
    sess.insert(0, "SessionID", np.arange(1, len(sess) + 1))
    return avail, sess


# --------------------------------------------------------------------------
# 4. PLANT BAD ROWS (R01-R05) INTO A COPY
# --------------------------------------------------------------------------
def plant_errors(clean, valid_charger_ids, seed, rate=0.04):
    rng = np.random.default_rng(seed)
    df = clean.copy()
    df["StartTime"] = df["StartTime"].dt.strftime("%Y-%m-%d %H:%M:%S")
    df["EndTime"] = df["EndTime"].dt.strftime("%Y-%m-%d %H:%M:%S")
    df["EnergyKWh"] = df["EnergyKWh"].astype(object)

    n_total = int(round(len(df) * rate))
    per = [n_total // 5 + (1 if i < n_total % 5 else 0) for i in range(5)]
    idx = rng.choice(len(df), size=n_total, replace=False)
    groups, pos = {}, 0
    for code, k in zip(["R01", "R02", "R03", "R04", "R05"], per):
        groups[code] = idx[pos:pos + k]
        pos += k

    detail = []
    # R01 end before start
    for i in groups["R01"]:
        st = datetime.strptime(df.at[i, "StartTime"], "%Y-%m-%d %H:%M:%S")
        old = df.at[i, "EndTime"]
        new = (st - timedelta(minutes=int(rng.integers(5, 121)))).strftime("%Y-%m-%d %H:%M:%S")
        df.at[i, "EndTime"] = new
        detail.append(("R01", df.at[i, "SessionID"], "EndTime", old, new))
    # R02 energy <= 0
    for j, i in enumerate(groups["R02"]):
        old = df.at[i, "EnergyKWh"]
        new = 0.0 if j % 2 == 0 else -round(float(rng.uniform(0.5, 20)), 2)
        df.at[i, "EnergyKWh"] = new
        detail.append(("R02", df.at[i, "SessionID"], "EnergyKWh", old, new))
    # R03 missing value (rotate across columns)
    cols = ["EnergyKWh", "EndTime", "StartTime", "SessionStatus"]
    for j, i in enumerate(groups["R03"]):
        c = cols[j % len(cols)]
        old = df.at[i, c]
        df.at[i, c] = np.nan
        detail.append(("R03", df.at[i, "SessionID"], c, old, ""))
    # R05 orphan ChargerID
    for i in groups["R05"]:
        old = df.at[i, "ChargerID"]
        new = int(rng.integers(901, 1000))
        assert new not in set(valid_charger_ids)
        df.at[i, "ChargerID"] = new
        detail.append(("R05", df.at[i, "SessionID"], "ChargerID", old, new))
    # R04 duplicate SessionID: copy rows, scatter them at random positions
    df["_key"] = np.arange(len(df), dtype=float)
    dups = df.loc[groups["R04"]].copy()
    dups["_key"] = rng.uniform(0, len(df), size=len(dups))
    for _, r in dups.iterrows():
        detail.append(("R04", r["SessionID"], "SessionID", r["SessionID"], r["SessionID"]))
    df = pd.concat([df, dups]).sort_values("_key").drop(columns="_key").reset_index(drop=True)

    detail_df = pd.DataFrame(detail, columns=["ErrorCode", "SessionID", "ColumnAffected",
                                              "OriginalValue", "PlantedValue"])
    detail_df["Description"] = detail_df["ErrorCode"].map(REJECT_DESC)
    detail_df = detail_df.sort_values(["ErrorCode", "SessionID"]).reset_index(drop=True)
    log = (detail_df.groupby("ErrorCode").size().rename("PlantedCount").reset_index())
    log["Description"] = log["ErrorCode"].map(REJECT_DESC)
    log.loc[len(log)] = ["TOTAL", int(log["PlantedCount"].sum()), "Total bad rows planted"]
    return df, log, detail_df


# --------------------------------------------------------------------------
# 5. QUICK VALIDATION (Step 8 summary stats)
# --------------------------------------------------------------------------
def validate(name, chargers, sess, avail):
    s = sess.copy()
    s["dur"] = (s["EndTime"] - s["StartTime"]).dt.total_seconds() / 60
    s["hour"] = s["StartTime"].dt.hour
    typ = s.merge(chargers[["ChargerID", "ChargerType", "StationID"]], on="ChargerID")
    print(f"\n===== {name.upper()} =====")
    print("sessions:", len(s), "| chargers:", len(chargers), "| availability rows:", len(avail))
    print("kWh  min/mean/max:", s.EnergyKWh.min(), round(s.EnergyKWh.mean(), 2), s.EnergyKWh.max())
    print("dur  min/mean/max:", s.dur.min(), round(s.dur.mean(), 1), s.dur.max())
    print(typ.groupby("ChargerType").agg(n=("SessionID", "count"),
                                         kwh=("EnergyKWh", "mean"), dur=("dur", "mean")).round(1))
    byhour = s.groupby("hour").size()
    print("sessions per hour:", byhour.to_dict())
    print("evening peak (17-21) share: %.1f%%" % (100 * byhour.loc[17:21].sum() / len(s)))
    print("sessions per station:", typ.groupby("StationID").size().to_dict())
    # overlap check per charger
    bad = 0
    for _, g in s.sort_values("StartTime").groupby("ChargerID"):
        bad += int((g["StartTime"].values[1:] < g["EndTime"].values[:-1]).sum())
    print("overlapping sessions on same charger:", bad)
    print("sessions crossing midnight: %.1f%%" %
          (100 * (s.StartTime.dt.date != s.EndTime.dt.date).mean()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="ev_data")
    args = ap.parse_args()

    stations, chargers = build_network()
    tariff = pd.DataFrame(TARIFF, columns=["TariffID", "ChargerType", "RatePerKWh", "EffectiveFrom"])

    for name, ids, (a, b), seed in [("prototype", PROTOTYPE_STATIONS, PROTO_RANGE, 42),
                                    ("full", [s[0] for s in STATIONS], FULL_RANGE, 2026)]:
        folder = os.path.join(args.out, name)
        os.makedirs(folder, exist_ok=True)
        st = stations[stations.StationID.isin(ids)].reset_index(drop=True)
        ch = chargers[chargers.StationID.isin(ids)].reset_index(drop=True)
        avail, sess = generate(ch, a, b, seed)
        validate(name, ch, sess, avail)
        dirty, log, detail = plant_errors(sess, ch.ChargerID.tolist(), seed + 1)

        out = sess.copy()
        for c in ["StartTime", "EndTime"]:
            out[c] = out[c].dt.strftime("%Y-%m-%d %H:%M:%S")
        st.to_csv(os.path.join(folder, "stations.csv"), index=False)
        ch.to_csv(os.path.join(folder, "chargers.csv"), index=False)
        tariff.to_csv(os.path.join(folder, "tariff.csv"), index=False)
        avail.to_csv(os.path.join(folder, "charger_availability.csv"), index=False)
        out.to_csv(os.path.join(folder, "charging_sessions.csv"), index=False)
        dirty.to_csv(os.path.join(folder, "charging_sessions_dirty.csv"), index=False)
        log.to_csv(os.path.join(folder, "planted_error_log.csv"), index=False)
        detail.to_csv(os.path.join(folder, "planted_error_detail.csv"), index=False)
        print("planted errors:\n", log.to_string(index=False))


if __name__ == "__main__":
    main()
