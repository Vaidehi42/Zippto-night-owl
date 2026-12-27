import streamlit as st
import pandas as pd
import plotly.express as px
import os

st.set_page_config(page_title="Zippto Night Owl", layout="wide")

DATA_DIR = os.path.dirname(__file__)

@st.cache_data
def load_data():
    fact = pd.read_csv(f"{DATA_DIR}/fact_orders_since_launch.csv.gz", parse_dates=["created_ist"])
    refunds = pd.read_csv(f"{DATA_DIR}/refunds_since_launch.csv", parse_dates=["created_ist"])
    store_nights = pd.read_csv(f"{DATA_DIR}/store_nights_cost.csv")
    exp_weekly = pd.read_csv(f"{DATA_DIR}/experiment_weekly_per_user.csv")
    city_margin = pd.read_csv(f"{DATA_DIR}/city_night_margin.csv")
    return fact, refunds, store_nights, exp_weekly, city_margin

fact, refunds, store_nights, exp_weekly, city_margin = load_data()

st.title("🌙 Zippto Night Owl — Night Delivery Dashboard")
st.caption("Orders since launch (28 Sep 2026). Night = 00:00–03:59 IST.")

# ---------------- Sidebar filters ----------------
st.sidebar.header("Filters")

cities = sorted(fact["city"].dropna().unique())
sel_cities = st.sidebar.multiselect("City", cities, default=cities)

hour_bands = sorted(fact["hour_band"].dropna().unique())
sel_bands = st.sidebar.multiselect("Hour band", hour_bands, default=hour_bands)

weeks = sorted(fact["week"].dropna().unique())
sel_weeks = st.sidebar.multiselect("Week", weeks, default=weeks)

exp_groups = sorted(fact["experiment_group"].dropna().unique())
sel_groups = st.sidebar.multiselect(
    "Experiment group", exp_groups, default=exp_groups,
    help="Rows with no experiment assignment (NaN) are always included."
)

mask = (
    fact["city"].isin(sel_cities)
    & fact["hour_band"].isin(sel_bands)
    & fact["week"].isin(sel_weeks)
    & (fact["experiment_group"].isin(sel_groups) | fact["experiment_group"].isna())
)
f = fact[mask].copy()

if f.empty:
    st.warning("No orders match the current filters.")
    st.stop()

# ---------------- KPI row ----------------
total_orders = len(f)
total_gmv = f["gmv"].sum()
aov = f["gmv"].mean()
avg_margin = f["order_level_margin"].mean()
on_time_pct = f["on_time"].mean() * 100

order_counts = f.groupby("customer_id").size()
repeat_rate = (order_counts >= 2).mean() * 100

k1, k2, k3, k4, k5, k6 = st.columns(6)
k1.metric("Orders", f"{total_orders:,}")
k2.metric("Net GMV", f"₹{total_gmv/1e5:,.1f}L")
k3.metric("AOV", f"₹{aov:,.0f}")
k4.metric("Avg margin / order", f"₹{avg_margin:,.1f}")
k5.metric("On-time %", f"{on_time_pct:.1f}%")
k6.metric("Repeat rate", f"{repeat_rate:.1f}%")

st.divider()

# ---------------- Tabs ----------------
tab1, tab2, tab3, tab4 = st.tabs(["Overview", "Margin breakdown", "Experiment readout", "Refunds"])

with tab1:
    c1, c2 = st.columns(2)
    with c1:
        daily = f.groupby(f["created_ist"].dt.date).size().reset_index(name="orders")
        daily.columns = ["date", "orders"]
        fig = px.line(daily, x="date", y="orders", title="Orders per day")
        st.plotly_chart(fig, use_container_width=True)
    with c2:
        by_band = f.groupby("hour_band").agg(orders=("order_id", "count"), gmv=("gmv", "sum")).reset_index()
        fig = px.bar(by_band, x="hour_band", y="orders", title="Orders by hour band", color="hour_band")
        st.plotly_chart(fig, use_container_width=True)

    st.subheader("Drill down: city → store")
    drill_city = st.selectbox("Pick a city to drill into its stores", sorted(f["city"].unique()))
    store_tbl = (
        f[f["city"] == drill_city]
        .groupby("store_id")
        .agg(orders=("order_id", "count"), gmv=("gmv", "sum"), avg_margin=("order_level_margin", "mean"))
        .reset_index()
        .sort_values("orders", ascending=False)
    )
    st.dataframe(store_tbl, use_container_width=True)

with tab2:
    c1, c2 = st.columns(2)
    with c1:
        margin_band = f.groupby("hour_band")["order_level_margin"].mean().reset_index()
        fig = px.bar(margin_band, x="hour_band", y="order_level_margin",
                     title="Avg contribution margin / order — night vs day",
                     color="hour_band", text_auto=".1f")
        fig.add_hline(y=0, line_dash="dash", line_color="gray")
        st.plotly_chart(fig, use_container_width=True)
    with c2:
        cm = city_margin[city_margin["city"].isin(sel_cities)] if "city" in city_margin.columns else city_margin
        fig = px.bar(cm, x="city", y=cm.columns[-1],
                     title="Night contribution margin / order, by city",
                     color="city", text_auto=".1f")
        fig.add_hline(y=0, line_dash="dash", line_color="gray")
        st.plotly_chart(fig, use_container_width=True)

    st.caption(
        "Night margin includes a share of the fixed per-store-night cost, pooled across all "
        "night-enabled store-nights since launch (including nights with zero orders) and divided "
        "by the number of night orders — see report.pdf, Section 3, for the full build."
    )

with tab3:
    st.subheader("Night orders per assigned user, by week since launch")
    ew = exp_weekly.melt(id_vars=exp_weekly.columns[0], var_name="experiment_group", value_name="night_orders_per_user")
    ew = ew.rename(columns={exp_weekly.columns[0]: "week_since_launch"})
    ew = ew[ew["experiment_group"].isin(sel_groups)] if sel_groups else ew
    fig = px.line(ew, x="week_since_launch", y="night_orders_per_user", color="experiment_group",
                  markers=True, title="Night orders / user — free_delivery vs control")
    st.plotly_chart(fig, use_container_width=True)
    st.caption(
        "The free_delivery lift is front-loaded (week 1-2) and converges to ~0 by week 8 — "
        "a novelty effect rather than a durable habit. See report.pdf, Section 5."
    )

    st.subheader("AOV and margin by experiment group (night orders only)")
    night_f = f[f["hour_band"].str.contains("Night", na=False)]
    grp = night_f.groupby("experiment_group").agg(
        orders=("order_id", "count"),
        aov=("gmv", "mean"),
        avg_margin=("order_level_margin", "mean"),
    ).reset_index()
    st.dataframe(grp, use_container_width=True)

with tab4:
    r = refunds[
        refunds["city"].isin(sel_cities) & refunds["hour_band"].isin(sel_bands)
    ].copy()
    r["abs_gmv"] = r["gmv"].abs()
    c1, c2 = st.columns(2)
    with c1:
        by_band = r.groupby("hour_band")["abs_gmv"].sum().reset_index()
        fig = px.bar(by_band, x="hour_band", y="abs_gmv", title="Refunded GMV by hour band", color="hour_band")
        st.plotly_chart(fig, use_container_width=True)
    with c2:
        by_city = r.groupby("city")["abs_gmv"].sum().reset_index().sort_values("abs_gmv", ascending=False)
        fig = px.bar(by_city, x="city", y="abs_gmv", title="Refunded GMV by city", color="city")
        st.plotly_chart(fig, use_container_width=True)

st.divider()
st.caption("Zippto Night Owl analysis — see report.pdf / README.md in the repo for the full write-up.")
