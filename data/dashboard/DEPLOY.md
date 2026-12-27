# Running and deploying the dashboard

## Run it locally first (to check it before deploying)
```bash
pip install -r requirements.txt
streamlit run app.py
```
This opens the dashboard in your browser at `http://localhost:8501`. Try the filters, tabs, and the city→store drill-down to make sure it looks right.

## Deploy for free (gives you the public link the brief asks for)

1. Put this folder (`app.py`, `requirements.txt`, and the 5 CSVs) into your GitHub repo — either at the root or in a subfolder like `dashboard/`.
2. Go to **share.streamlit.io** and sign in with your GitHub account.
3. Click **New app** → pick your repo → set the main file path to `app.py` (or `dashboard/app.py` if you put it in a subfolder).
4. Click **Deploy**. It installs `requirements.txt` automatically and gives you a public URL like `https://<something>.streamlit.app`.
5. Paste that URL into your repo's `README.md` as your dashboard link.

That's the whole M5 deliverable — no desktop install, no GUI clicking, fully scripted and testable before you ship it.
