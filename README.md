# 🚗 Rakrot (รักรถ) - Car Maintenance & Fuel Tracking App

<p align="center">
  <img src="assets/icon/Rukrot.png" width="120" alt="Rakrot Logo" />
</p>

<p align="center">
  <b>แอปพลิเคชันบันทึกการซ่อมบำรุงและดูแลรักษารถยนต์ สำหรับคนรักรถ</b><br>
  พัฒนาด้วย <b>Flutter</b> • รองรับทั้ง <b>iOS</b> และ <b>Android</b>
</p>

---

## 🌟 ฟีเจอร์เด่นของระบบ (Key Features)

### 🚘 1. จัดการข้อมูลรถยนต์หลายคัน (Multi-Car Support)
- เพิ่ม แก้ไข และลบข้อมูลรถยนต์ได้ไม่จำกัดคัน (ชื่อรุ่น, เลขทะเบียน, ปีรถ, รูปถ่าย)
- **Hero Car Carousel Slider:** สไลด์การ์ดรูปภาพรถยนต์บน Dashboard สามารถ Swipe สลับเลือกดูสถิติและค่าใช้จ่ายของรถแต่ละคันได้อย่างสะดวก

### 🛠️ 2. ประวัติการซ่อมบำรุง (Service History Logs)
- บันทึกรายการซ่อมบำรุง อะไหล่ เลขไมล์ปัจจุบัน ค่าใช้จ่าย และหมายเหตุอู่ซ่อม
- **Search & Filter:** ระบบค้นหาประวัติการซ่อมตามคีย์เวิร์ด (เช่น ชื่ออะไหล่, ทะเบียน) ได้ทันที
- **Auto-Schedule Reminders:** สวิตช์ตั้งเตือนเช็คระยะรอบถัดไปให้อัตโนมัติ (+10,000 กม.) เมื่อกดลงบันทึกซ่อม

### ⛽ 3. ประวัติการเติมน้ำมันและเช็คราคาเรียลไทม์ (Fuel Log & Realtime API)
- บันทึกการเติมน้ำมัน ประเภทน้ำมัน จำนวนเงิน และคำนวณปริมาณลิตรให้อัตโนมัติ
- เชื่อมต่อ API ราคาน้ำมันเรียลไทม์ในประเทศไทย พร้อมระบบ Fallback รองรับการทำงาน Offline

### 🔔 4. ระบบแจ้งเตือนตามระยะทางและเวลา (Smart Maintenance Reminders)
- ตั้งการแจ้งเตือนล่วงหน้าได้ 2 แบบ: **ตามวันที่/เวลา** (มีระบบ Push Notification) หรือ **ตามเลขไมล์**
- แสดงป้ายสถานะสีชัดเจน (🟢 ปกติ, 🟠 ใกล้ถึงกำหนด, 🔴 เลยกำหนด)

### 📊 5. กราฟวิเคราะห์ค่าใช้จ่าย (Interactive Expenses & Fuel Analytics)
- กราฟวงกลม (Pie Chart) แสดงสัดส่วนค่าซ่อมบำรุง vs ค่าน้ำมัน
- กราฟเส้น (Line Chart) แสดงแนวโน้มค่าใช้จ่ายรายเดือนด้วย `fl_chart`

### 📄 6. ออกรายงานประวัติการซ่อมเป็น PDF (PDF Service Report)
- สร้างและพรีวิวเอกสาร PDF สรุปประวัติการซ่อมบำรุงและประวัติน้ำมันของรถแต่ละคันอย่างสวยงาม สามารถพิมพ์ (Print) หรือแชร์ (Share) ผ่านแอปพลิเคชันอื่นได้ด้วย `pdf` และ `printing`

### 💾 7. สำรองและคืนค่าข้อมูล (JSON Data Backup & Restore)
- ส่งออกข้อมูลรถและประวัติทั้งหมดเป็นไฟล์ JSON เพื่อสำรองไว้
- สามารถนำเข้า (Restore) ข้อมูลจาก JSON กลับคืนสู่ฐานข้อมูลได้ตลอดเวลา

### 🌙 8. ระบบธีมโหมดมืด (Dark Mode / Light Mode)
- รองรับธีมสว่างและธีมมืด (Midnight Slate Palette) เพื่อการถนอมสายตา

---

## 🏗️ สถาปัตยกรรมและเทคโนโลยี (Architecture & Tech Stack)

แอปพลิเคชันได้รับการจัดโครงสร้างตามหลัก **Clean Architecture / Layered Architecture**:

- **Framework:** Flutter (Material Design 3)
- **State Management:** Provider (`AppState` - Single Source of Truth)
- **Database:** Hive Box (Local Fast NoSQL Engine)
- **Key Libraries:**
  - `fl_chart`: ^0.69.0 (Data Visualization Charts)
  - `pdf`: ^3.11.1 & `printing`: ^5.13.2 (PDF Document Generator & Print)
  - `flutter_local_notifications`: ^17.2.2 & `timezone`: ^0.9.4 (Scheduled Push Notifications)
  - `image_picker`: ^1.0.0 (Car Photo Selector)
  - `http`: ^1.5.0 (Oil Price API Client)
  - `intl`: ^0.19.0 (DateFormatting & Thai Currency Formatting)

---

## 📁 โครงสร้างโปรเจกต์ (Project Structure)

```
lib/
├── core/                         # ค่าคอนฟิกกลาง (AppColors, AppTheme)
│   ├── constants/
│   │   └── app_colors.dart
│   └── theme/
│       └── app_theme.dart
│
├── data/                         # Data Layer (Database & Models)
│   ├── data_service.dart
│   └── models/
│       ├── car_model.dart
│       └── car_model.g.dart
│
├── providers/                    # State Management Layer
│   └── app_state.dart            # Global Provider
│
├── services/                     # Business & System Services
│   ├── fallback_oil_prices.dart
│   ├── notification_service.dart
│   ├── oil_price_service.dart
│   └── pdf_service.dart          # PDF Report Generator
│
├── screens/                      # Presentation Layer (UI Screens)
│   ├── dashboard/                # หน้า Dashboard หลัก
│   │   ├── dashboard_screen.dart
│   │   └── widgets/              # Analytics & Car Carousel Widgets
│   ├── fuel/                     # หน้าประวัติเติมน้ำมัน
│   ├── garage/                   # หน้าโรงรถและรายละเอียดรถ
│   ├── reminders/                # หน้าการแจ้งเตือน
│   ├── service/                  # หน้าประวัติซ่อมบำรุง
│   ├── settings/                 # หน้าตั้งค่าและสำรองข้อมูล
│   └── splash/                   # หน้า Splash Screen
│
├── widgets/                      # Shared Reusable Widgets
│   └── shared/
│       ├── confirm_delete_dialog.dart
│       ├── custom_loading_overlay.dart
│       ├── empty_state_widget.dart
│       └── section_title.dart
│
└── main.dart                     # Application Entrypoint
```

---

## 🚀 ขั้นตอนการติดตั้งและเปิดใช้งาน (Getting Started)

### ความต้องการของระบบ (Prerequisites)
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (เวอร์ชัน 3.0.0 ขึ้นไป)
- Dart SDK 2.17.0+

### ขั้นตอนการรันโปรเจกต์:

1. **Clone Repository:**
   ```bash
   git clone https://github.com/your-username/rakrot.git
   cd rakrot
   ```

2. **ดาวน์โหลด Dependencies:**
   ```bash
   flutter pub get
   ```

3. **รันโปรเจกต์:**
   ```bash
   flutter run
   ```

---

## 📄 ใบอนุญาต (License)

โปรเจกต์นี้จัดทำขึ้นภายใต้ **MIT License** - สามารถนำไปศึกษาและพัฒนาต่อยอดได้ฟรี

---

<p align="center">
  พัฒนาด้วย ❤️ สำหรับคนรักรถ • <b>Rakrot Application</b>
</p>
