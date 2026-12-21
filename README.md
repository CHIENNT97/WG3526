# WG3526 BY NTC — WWAN Web Dashboard

Dashboard web độc lập (giao diện tiếng Việt, hỗ trợ máy tính & điện thoại) dành cho OpenWrt / XWRT trên WG3526. Tự động nhận diện và hiển thị riêng cho 3 dòng card WWAN:

- **Dell DW5829e (`T77W968`)**
- **Fibocom L860-GL**
- **Quectel EC20F**

Tính năng: xem sóng, khoá band & điều khiển AT, đọc/gửi/xóa SMS, chỉnh Wi-Fi (2.4G/5G), chỉnh TTL toàn modem (`fw4`/`nftables`), quản lý thiết bị kết nối & chặn MAC, Ping Watchdog tự lấy lại sóng / reboot modem.

> Giao diện LuCI gốc vẫn được giữ tại `/cgi-bin/luci/`. Gói không ghi đè trực tiếp `/www/index.html` trong bước cài gói (tránh xung đột với `luci-base`) mà dùng `uci-defaults` để sao lưu `/www/index.html.luci.bak` và kích hoạt dashboard ở lần khởi động đầu tiên.

---

## 1. Đưa mã nguồn lên GitHub

Tạo một repository mới trên GitHub (ví dụ `wg3526-wwan-web`), sau đó chạy trong thư mục dự án:

```bash
git remote add origin https://github.com/<USERNAME>/wg3526-wwan-web.git
git branch -M main
git push -u origin main
```

---

## 2. Kéo về để build ROM OpenWrt / XWRT

### Cách 1: Clone trực tiếp vào thư mục `package/`

```bash
cd openwrt
git clone https://github.com/<USERNAME>/wg3526-wwan-web.git package/wg3526-wwan-web
```

### Cách 2: Khai báo qua `feeds.conf.default`

Thêm dòng sau vào `feeds.conf.default`:

```text
src-git wg3526wwan https://github.com/<USERNAME>/wg3526-wwan-web.git
```

Sau đó cập nhật feeds:

```bash
./scripts/feeds update wg3526wwan
./scripts/feeds install wg3526-wwan-web
```

---

## 3. Chọn gói khi build ROM

Trong `make menuconfig`:

```text
Network --->
    WWAN --->
        <*> wg3526-wwan-web
```

Hoặc chỉ cần thêm 1 dòng sau vào file `.config`:

```ini
CONFIG_PACKAGE_wg3526-wwan-web=y
```

Khi kích chọn `wg3526-wwan-web`, OpenWrt / XWRT sẽ **tự động chọn toàn bộ** 9 gói phụ thuộc:
`uhttpd`, `lua`, `luci-base`, `luci-lib-jsonc`, `luci-lib-nixio`, `comgt`, `atinout`, `modemmanager`, `firewall4`.

> Lưu ý: gói `atinout` nằm trong feed `modemfeed` (đã có sẵn trên source XWRT của bạn). Nếu build trên source OpenWrt gốc chưa có `modemfeed`, hãy thêm feed chứa `atinout` trước khi chạy `make menuconfig`.

---

## 4. Test nhanh trực tiếp trên router (không cần build lại ROM)

Dùng script PowerShell [deploy.ps1](deploy.ps1) để đẩy toàn bộ file (tự chuyển CRLF -> LF) qua SSH:

```powershell
.\deploy.ps1
# Hoặc chỉ định IP khác:
.\deploy.ps1 -Router root@192.168.1.1
```
