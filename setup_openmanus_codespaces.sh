#!/bin/bash
# سكربت شامل لتثبيت وتشغيل OpenManus على GitHub Codespaces مع واجهة Streamlit

set -e

echo "🚀 بدء عملية التثبيت لـ OpenManus على Codespaces..."

# تحديث النظام وتثبيت المتطلبات الأساسية
sudo apt update && sudo apt upgrade -y
sudo apt install -y git python3 python3-venv python3-pip curl build-essential nodejs

# تنزيل المشروع إذا لم يكن موجود
if [ ! -d "OpenManus" ]; then
  git clone https://github.com/FoundationAgents/OpenManus.git
fi
cd OpenManus

# إنشاء بيئة افتراضية
if [ ! -d ".venv" ]; then
  python3 -m venv .venv
fi
source .venv/bin/activate

# تحديث pip وتثبيت numpy أولاً لتجنب مشاكل البناء
pip install --upgrade pip
pip install numpy --prefer-binary

# تثبيت باقي المتطلبات
pip install -r requirements.txt

# تثبيت Streamlit للواجهة
pip install streamlit

# نسخ ملف التكوين إذا لم يكن موجود
if [ ! -f config/config.toml ]; then
  cp config/config.example.toml config/config.toml
fi

# إعداد مفتاح API
echo "----------------------------------------"
echo "🔑 خيارات إعداد مفتاح API:"
echo "1) إدخال المفتاح الآن"
echo "2) تخطي (تعديله لاحقًا في config/config.toml)"
echo "----------------------------------------"

read -p "اختر (1 أو 2): " CHOICE

if [ "$CHOICE" == "1" ]; then
    read -p "أدخل مفتاح OpenAI API (مثال: sk-...): " API_KEY
    sed -i "s|api_key = .*|api_key = \"$API_KEY\"|g" config/config.toml
    echo "✅ تم حفظ مفتاح API في ملف التكوين."
else
    echo "⚠️ تم التخطي. يمكنك تعديل ملف config/config.toml لاحقًا."
fi

echo "✅ تم الإعداد بنجاح"
echo "▶️ الآن سيتم تشغيل واجهة OpenManus على Streamlit..."

# إنشاء ملف واجهة ويب بسيطة إذا لم يكن موجود
if [ ! -f web_ui.py ]; then
cat << 'EOF' > web_ui.py
import streamlit as st
from main import run_agent  # تأكد أن main.py فيه دالة run_agent(prompt)

st.set_page_config(page_title="OpenManus WebUI", layout="wide")
st.title("🤖 OpenManus Web Interface")

task = st.text_area("أدخل مهمتك هنا:", "")

if st.button("تشغيل"):
    if task.strip():
        with st.spinner("جارٍ التنفيذ..."):
            try:
                response = run_agent(task)
                st.success("✅ تم التنفيذ")
                st.code(response)
            except Exception as e:
                st.error(f"❌ حدث خطأ: {e}")
    else:
        st.warning("⚠️ الرجاء إدخال نص أولًا")
EOF
fi

# تشغيل Streamlit على البورت 8501 لجميع العناوين
streamlit run web_ui.py --server.port 8501 --server.address 0.0.0.0
