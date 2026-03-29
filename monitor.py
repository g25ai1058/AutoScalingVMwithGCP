import psutil
import time
import os
from datetime import datetime
from zoneinfo import ZoneInfo 

THRESHOLD = 75

while True:
    cpu = psutil.cpu_percent(interval=5)
    
    current_time = datetime.now(ZoneInfo("Asia/Kolkata")).strftime("%Y-%m-%d %H:%M:%S")  # format the time zone from universal time to IST
    
    print(f"[{current_time}] CPU Usage: {cpu}%")

    if cpu > THRESHOLD:
        print("⚠️ CPU threshold exceeded the desired limit! Triggering scaling...")
        os.system("bash scale_to_gcp1.sh")

    time.sleep(10)
