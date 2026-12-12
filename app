import os
import numpy as np
import pandas as pd
import streamlit as st
import requests
from datetime import datetime

st.set_page_config(page_title="MOS Trading Bot", page_icon="📊", layout="wide")

# -------------------- Language --------------------
if "lang" not in st.session_state:
    st.session_state.lang = "AR"

col_lang1, col_lang2 = st.columns([5, 1])
with col_lang2:
    st.session_state.lang = st.selectbox("Language / اللغة", ["AR", "EN"],
                                         index=0 if st.session_state.lang == "AR" else 1)

AR = st.session_state.lang == "AR"
T = {
    "title": "بوت MOS للتداول" if AR else "MOS Trading Bot",
    "subtitle": "مختبر تعليمي لمحاكاة متابعة الأسواق — لا ينفذ تداولات حقيقية." if AR else "Educational market-monitoring simulator — no real trades are placed.",
    "market": "السوق" if AR else "Market",
    "sa": "السوق السعودي" if AR else "Saudi Market",
    "us": "السوق الأمريكي" if AR else "US Market",
    "watch": "قائمة المراقبة" if AR else "Watchlist",
    "portfolio": "المحفظة الافتراضية" if AR else "Paper Portfolio",
    "balance": "الرصيد الافتراضي" if AR else "Virtual Balance",
    "value": "قيمة المحفظة" if AR else "Portfolio Value",
    "pnl": "الربح/الخسارة الافتراضية" if AR else "Simulated P/L",
    "chart": "حركة السعر التجريبية" if AR else "Demo Price History",
    "analysis": "التحليل التعليمي" if AR else "Educational Analysis",
    "signal": "قراءة المؤشر" if AR else "Indicator Reading",
    "neutral": "محايد — راقب ولا تستنتج قراراً من مؤشر واحد." if AR else "Neutral — do not infer a decision from one indicator.",
    "low": "RSI منخفض نسبياً؛ هذه ملاحظة تعليمية وليست توصية." if AR else "RSI is relatively low; educational observation, not a recommendation.",
    "high": "RSI مرتفع نسبياً؛ هذه ملاحظة تعليمية وليست توصية." if AR else "RSI is relatively high; educational observation, not a recommendation.",
    "alerts": "التنبيهات" if AR else "Alerts",
    "telegram": "تنبيه تيليجرام تجريبي" if AR else "Telegram demo alert",
    "send": "إرسال رسالة اختبار" if AR else "Send test message",
    "telegram_note": "أضف TELEGRAM_BOT_TOKEN و TELEGRAM_CHAT_ID كمتغيرات بيئة لتفعيل إرسال رسالة اختبار. لا تضع الأسرار داخل الكود." if AR else "Set TELEGRAM_BOT_TOKEN and TELEGRAM_CHAT_ID as environment variables to enable a test message. Never put secrets in source code.",
    "no_telegram": "تيليجرام غير مهيأ؛ ستظهر التنبيهات داخل لوحة التحكم فقط." if AR else "Telegram is not configured; alerts will appear only in this dashboard.",
    "disclaimer": "هذه بيانات مولدة للتجربة وليست أسعاراً مباشرة. لا تستخدمها لاتخاذ قرارات مالية." if AR else "These are generated demo data, not live prices. Do not use them for financial decisions.",
    "footer": "MOS Trading Bot V1.0 • محاكاة تعليمية فقط" if AR else "MOS Trading Bot V1.0 • Educational simulation only",
    "refresh": "تحديث بيانات التجربة" if AR else "Refresh demo data",
    "last": "آخر تحديث" if AR else "Last update",
    "how": "كيف تقرأ اللوحة؟" if AR else "How to read this dashboard",
    "how_text": "الأسعار والمؤشرات هنا مولدة عشوائياً لأغراض التعلم. RSI أداة وصفية تقيس زخم الحركة، ولا تتنبأ وحدها باتجاه السعر. جرّب مقارنة أكثر من مؤشر وتسجيل ملاحظاتك." if AR else "Prices and indicators are randomly generated for learning. RSI describes momentum and does not predict price direction by itself. Compare multiple indicators and record your observations.",
}

st.title("🟣 " + T["title"])
st.caption(T["subtitle"])
st.warning("⚠️ " + T["disclaimer"])

# -------------------- Demo data --------------------
sa_symbols = ["2222.SR", "1120.SR", "1180.SR", "2010.SR"]
us_symbols = ["AAPL", "MSFT", "NVDA", "SPY"]
sa_names = ["أرامكو", "مصرف الراجحي", "الأهلي السعودي", "سابك"]
us_names = ["Apple", "Microsoft", "NVIDIA", "S&P 500 ETF"]

def make_series(symbol, seed, start):
    rng = np.random.default_rng(seed)
    changes = rng.normal(0.0005, 0.014, 90)
    vals = start * np.cumprod(1 + changes)
    dates = pd.date_range(end=pd.Timestamp.today().normalize(), periods=90, freq="D")
    return pd.DataFrame({"Date": dates, "Close": vals})

def rsi(series, period=14):
    delta = series.diff()
    gain = delta.clip(lower=0).rolling(period).mean()
    loss = (-delta.clip(upper=0)).rolling(period).mean()
    rs = gain / loss.replace(0, np.nan)
    return 100 - (100 / (1 + rs))

sa_data = {
    "2222.SR": make_series("2222.SR", 12, 27.0),
    "1120.SR": make_series("1120.SR", 21, 85.0),
    "1180.SR": make_series("1180.SR", 31, 32.0),
    "2010.SR": make_series("2010.SR", 41, 65.0),
}
us_data = {
    "AAPL": make_series("AAPL", 52, 230.0),
    "MSFT": make_series("MSFT", 62, 480.0),
    "NVDA": make_series("NVDA", 72, 175.0),
    "SPY": make_series("SPY", 82, 600.0),
}

if "market" not in st.session_state:
    st.session_state.market = "SA"
market_label = st.radio(T["market"], ["SA", "US"],
                        format_func=lambda x: T["sa"] if x == "SA" else T["us"],
                        horizontal=True, key="market")
data = sa_data if market_label == "SA" else us_data
names = sa_names if market_label == "SA" else us_names
symbols = list(data.keys())

if "virtual_balance" not in st.session_state:
    st.session_state.virtual_balance = 500.0
if "virtual_positions" not in st.session_state:
    st.session_state.virtual_positions = []

# Portfolio calculations: all simulated and isolated from brokers.
positions_value = sum(p["units"] * float(data[p["symbol"]]["Close"].iloc[-1])
                      for p in st.session_state.virtual_positions if p["symbol"] in data)
portfolio_value = st.session_state.virtual_balance + positions_value
pnl = portfolio_value - 500.0

c1, c2, c3 = st.columns(3)
c1.metric(T["balance"], f"{st.session_state.virtual_balance:,.2f} SAR")
c2.metric(T["value"], f"{portfolio_value:,.2f} SAR")
c3.metric(T["pnl"], f"{pnl:+,.2f} SAR", delta=f"{pnl:+,.2f} SAR")

st.subheader(T["watch"])
rows = []
for i, sym in enumerate(symbols):
    df = data[sym].copy()
    last = float(df["Close"].iloc[-1])
    prev = float(df["Close"].iloc[-2])
    change = (last / prev - 1) * 100
    current_rsi = float(rsi(df["Close"]).iloc[-1])
    rows.append({
        "Name": names[i],
        "Symbol": sym,
        "Demo Price": round(last, 2),
        "Daily Change %": round(change, 2),
        "RSI (14)": round(current_rsi, 1) if not np.isnan(current_rsi) else None
    })
watch_df = pd.DataFrame(rows)
st.dataframe(watch_df, use_container_width=True, hide_index=True)

st.subheader(T["chart"])
selected = st.selectbox("Symbol", symbols, format_func=lambda s: f"{s}")
chart_df = data[selected].set_index("Date")[["Close"]]
st.line_chart(chart_df, use_container_width=True)

selected_df = data[selected]
current_rsi = float(rsi(selected_df["Close"]).iloc[-1])
st.subheader(T["analysis"])
if np.isnan(current_rsi):
    reading = T["neutral"]
elif current_rsi < 30:
    reading = T["low"]
elif current_rsi > 70:
    reading = T["high"]
else:
    reading = T["neutral"]
st.info(f"{T['signal']}: RSI(14) = {current_rsi:.1f} — {reading}")

with st.expander(T["how"]):
    st.write(T["how_text"])

# -------------------- Paper simulation --------------------
st.subheader(T["portfolio"])
st.caption("Simulation only. No broker connection, order routing, or real-money trading.")
with st.form("paper_form"):
    sym_to_sim = st.selectbox("Demo symbol", symbols)
    units = st.number_input("Units (virtual)", min_value=0.0, value=1.0, step=1.0)
    submitted = st.form_submit_button("Add simulated position")
    if submitted:
        price = float(data[sym_to_sim]["Close"].iloc[-1])
        cost = units * price
        if units <= 0:
            st.error("Units must be greater than zero.")
        elif cost > st.session_state.virtual_balance:
            st.error("Insufficient virtual balance for this demo position.")
        else:
            st.session_state.virtual_balance -= cost
            st.session_state.virtual_positions.append({"symbol": sym_to_sim, "units": units, "entry": price})
            st.success("Simulated position added.")
            st.rerun()

if st.session_state.virtual_positions:
    pos_rows = []
    for p in st.session_state.virtual_positions:
        current = float(data[p["symbol"]]["Close"].iloc[-1]) if p["symbol"] in data else p["entry"]
        pos_rows.append({"Symbol": p["symbol"], "Units": p["units"], "Demo Entry": round(p["entry"], 2),
                         "Latest Demo Price": round(current, 2),
                         "Unrealized Demo P/L": round((current-p["entry"])*p["units"], 2)})
    st.dataframe(pd.DataFrame(pos_rows), use_container_width=True, hide_index=True)
else:
    st.info("No simulated positions yet.")

# -------------------- Alerts --------------------
st.subheader(T["alerts"])
st.write(T["no_telegram"])
st.caption(T["telegram_note"])
token = os.getenv("TELEGRAM_BOT_TOKEN")
chat_id = os.getenv("TELEGRAM_CHAT_ID")
if st.button(T["send"]):
    if not token or not chat_id:
        st.warning("Telegram credentials are not configured.")
    else:
        try:
            msg = "MOS Trading Bot: Telegram test alert. Educational simulation only."
            resp = requests.post(f"https://api.telegram.org/bot{token}/sendMessage",
                                 data={"chat_id": chat_id, "text": msg}, timeout=10)
            if resp.ok:
                st.success("Test alert sent.")
            else:
                st.error("Telegram returned an error. Check configuration.")
        except requests.RequestException:
            st.error("Could not reach Telegram. Try again later.")

st.caption(f"{T['last']}: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')} • {T['footer']}")
