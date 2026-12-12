# MOS Trading Bot V1.0

Educational bilingual web dashboard for paper-trading practice.

## Important limitations
- Uses generated demo price series only.
- Does not connect to a broker or place real orders.
- The portfolio is simulated and resets when the app session is cleared.
- RSI is an educational indicator, not a standalone prediction or recommendation.
- No real-time market data is included in this version.

## Run locally
1. Install Python 3.10 or newer.
2. Open a terminal in this folder.
3. Install dependencies:
   `pip install -r requirements.txt`
4. Start the app:
   `streamlit run app.py`

## Optional Telegram test alert
Set environment variables before running the app:
- `TELEGRAM_BOT_TOKEN`
- `TELEGRAM_CHAT_ID`

Do not paste tokens into app.py or share them publicly.

## Next development steps
1. Persistent paper portfolio storage.
2. Verified market-data provider integration with proper permissions.
3. Backtesting with fees, slippage, and out-of-sample testing.
4. More indicators and alert rules.
5. Deployment with secrets stored securely