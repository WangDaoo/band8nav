# Band8 Nav

**Chỉ đường từng chỗ rẽ lên Xiaomi Smart Band 8 (bản thường) — cho cả Android và iPhone.**
Mã nguồn mở, miễn phí, không quảng cáo. [English below](#english)

```
┌──────────────┐
│ → RẼ PHẢI    │   ← vòng tay rung khi còn 500 m, 200 m, 50 m
│   · 200 m    │
│ Phố Đinh     │
│ Tiên Hoàng   │
└──────────────┘
```

## Vì sao cần app này?

Mi Band 8 bản thường **không cài được app bên thứ ba** và không có màn hình dẫn đường, nên không hiện được bản đồ.
Vì vậy Band8 Nav gửi chỉ dẫn dưới dạng **thông báo ngắn** trên điện thoại; Mi Fitness (hoặc Gadgetbridge)
chuyển thông báo đó lên vòng tay như mọi thông báo khác. Không cần mã xác thực, không cần sửa firmware.

| | Android | iPhone |
|---|---|---|
| Nguồn chỉ dẫn | Đọc thông báo dẫn đường của **Google Maps** | App tự dẫn đường (bản đồ **OpenStreetMap**, tìm đường **Valhalla**) |
| Bạn dùng | Google Maps như bình thường | Mở Band8 Nav, chọn điểm đến, bấm *Bắt đầu* |
| Chuyển lên vòng tay | Mi Fitness hoặc Gadgetbridge | Mi Fitness |

Vòng tay chỉ rung vào những lúc cần (khi có chỉ dẫn mới và khi còn cách chỗ rẽ 500/200/50 m — chỉnh được),
không rung liên tục theo từng mét như thông báo gốc của Google Maps.

## Tải về

Vào [Releases](../../releases) (hoặc tab **Actions** → lần build mới nhất → *Artifacts*):

- `Band8Nav-android.apk` — cài trực tiếp trên Android 8.0 trở lên.
- `Band8Nav-ios-unsigned.ipa` — bản **chưa ký**, cần cài bằng [AltStore](https://altstore.io),
  [Sideloadly](https://sideloadly.io) hoặc TrollStore (ký bằng Apple ID của bạn; Apple ID miễn phí phải ký lại sau 7 ngày).
  Nếu có Mac, bạn cũng có thể tự build bằng Xcode (xem [Tự build](#tự-build)).

## Cài đặt trên Android

1. Cài APK, mở **Band8 Nav**.
2. Ở dòng *Đọc thông báo*, bấm **Cấp quyền** → bật Band8 Nav.
   *Android 13+*: nếu mục này bị mờ ("Cài đặt bị hạn chế"), bấm **Thông tin ứng dụng** → menu ⋮ góc phải
   → **Cho phép cài đặt bị hạn chế**, rồi thử lại.
3. Cho phép **hiện thông báo** và đặt **không giới hạn pin** (để app không bị tắt khi khoá màn hình).
4. Trong **Mi Fitness** → thiết bị → **Thông báo ứng dụng**: bật cho **Band8 Nav**.
   Nên **tắt** thông báo của **Google Maps** để vòng tay không rung hai lần.
   (Dùng Gadgetbridge thì bật Band8 Nav trong *Thông báo → Danh sách ứng dụng*.)
5. Bấm **Gửi thử lên vòng tay** — vòng tay sẽ rung 3 lần (cách nhau 5 giây) với các chỉ dẫn mẫu.
6. Mở Google Maps, bắt đầu dẫn đường như bình thường. Xong.

Hướng rẽ được nhận ra từ **biểu tượng mũi tên** trong thông báo của Google Maps (so khớp với bảng biểu tượng
của Gadgetbridge), nên chạy được với mọi ngôn ngữ; nếu không khớp sẽ đoán từ chữ (tiếng Việt / tiếng Anh).

## Cài đặt trên iPhone

1. Cài IPA, mở **Band8 Nav**, cho phép **vị trí** và **thông báo**.
2. Trong **Mi Fitness** → thiết bị → **Thông báo ứng dụng**: bật thông báo và bật **Band8 Nav**
   (hoặc mục *Ứng dụng khác* nếu không thấy tên app).
3. Vào ⚙︎ **Cài đặt** trong app → **Gửi thông báo thử** để kiểm tra vòng tay.
4. Tìm địa điểm (hoặc **nhấn giữ** trên bản đồ), chọn phương tiện (**Xe máy** / Ô tô / Xe đạp / Đi bộ), bấm **Bắt đầu**.
   Có thể khoá màn hình — app vẫn dẫn đường ở chế độ nền. Bấm **Mô phỏng** để chạy thử dọc tuyến đường mà không cần đi.

Ghi chú: iOS không cho app đọc thông báo của app khác, nên trên iPhone Band8 Nav phải tự dẫn đường.
Lộ trình lấy từ máy chủ Valhalla công cộng của FOSSGIS (cần mạng; tự tìm đường lại khi đi lệch).

## Câu hỏi thường gặp

- **Vòng tay có hiện bản đồ không?** Không. Band 8 chỉ hiện thông báo chữ (mũi tên, khoảng cách, tên đường)
  ở mọi phiên bản firmware. Muốn có màn hình dẫn đường trên cổ tay:
  **Xiaomi Smart Band 10 + điện thoại Android** thì dùng [BandNav](https://github.com/minhngoc2512/bandnav)
  (màn hình dẫn đường cố định, có thể kèm ảnh bản đồ gần chỗ rẽ; không hỗ trợ iPhone);
  **iPhone** thì dùng Apple Watch (Apple Maps / Google Maps).
- **Vòng tay / đồng hồ khác có dùng được Band8 Nav không?** Về nguyên tắc, thiết bị nào nhận thông báo app qua
  Mi Fitness (hoặc Gadgetbridge) đều nhận được, nhưng mới được thiết kế cho Band 8 thường và chưa thử trên máy khác.
- **Vòng tay không rung?** Kiểm tra lại Mi Fitness → Thông báo ứng dụng; tắt chế độ *Không làm phiền* trên vòng tay;
  một số máy chỉ chuyển thông báo khi **khoá màn hình** điện thoại (tuỳ chọn trong Mi Fitness).
- **Rung nhiều quá?** Bỏ bớt mốc khoảng cách hoặc tắt *Báo ngay khi có chỉ dẫn mới*.

## Tự build

```bash
# Android (JDK 17+)
cd android && ./gradlew testDebugUnitTest assembleRelease

# iOS (macOS + Xcode 15+)
brew install xcodegen
cd ios && xcodegen generate && open Band8Nav.xcodeproj
```

GitHub Actions build APK và IPA cho mỗi lần push; push tag `v*` sẽ đính kèm file vào Release.
Để APK được ký bằng khoá cố định (cập nhật đè lên bản cũ), thêm secrets
`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.

## Ghi công & giấy phép

- Ý tưởng từ [BandNav](https://github.com/minhngoc2512/bandnav) (minhngoc2512, dành cho Xiaomi Smart Band 10). Band8 Nav được viết mới hoàn toàn,
  không dùng mã của app BandNav.
- Bảng nhận dạng mũi tên Google Maps lấy từ [Gadgetbridge](https://codeberg.org/Freeyourgadget/Gadgetbridge)
  (`GoogleMapsNotificationHandler`, AGPL-3.0) — vì vậy dự án này dùng giấy phép **AGPL-3.0** (xem [LICENSE](LICENSE)).
- Tìm đường: [Valhalla](https://github.com/valhalla/valhalla), máy chủ công cộng của [FOSSGIS](https://fossgis.de).
  Dữ liệu bản đồ © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
  Tìm địa điểm: Apple Maps và [Photon](https://photon.komoot.io) (komoot).
- Không liên kết với Xiaomi hay Google. "Xiaomi", "Mi Band", "Google Maps" là nhãn hiệu của chủ sở hữu tương ứng.

---

## English

**Turn-by-turn directions on the regular Xiaomi Smart Band 8, for Android and iPhone.** Free and open source.

The regular Band 8 cannot run third-party apps, so Band8 Nav sends each direction as a short phone notification
("→ TURN RIGHT · 200 m") that Mi Fitness or Gadgetbridge forwards to the band. The band only vibrates
on a new instruction and at configurable distances (500/200/50 m by default).

- **Android** reads the ongoing navigation notification of **Google Maps** (a NotificationListenerService).
  The turn direction comes from the arrow icon, matched against Gadgetbridge's icon table, with a text fallback.
  Setup: grant notification access (Android 13+: *App info → ⋮ → Allow restricted settings* first),
  allow notifications, disable battery optimisation, then enable Band8 Nav under
  *Mi Fitness → device → App notifications* (and turn Google Maps notifications off there).
- **iPhone** cannot read other apps' notifications, so the app navigates by itself: search a place or long-press the map,
  pick a vehicle (motorcycle / car / bike / walk), press *Start*. Routing by the public FOSSGIS
  [Valhalla](https://github.com/valhalla/valhalla) server on OpenStreetMap data, automatic rerouting,
  background location. The IPA from CI is **unsigned** — install it with AltStore, Sideloadly or TrollStore,
  or build it yourself with Xcode (`cd ios && xcodegen generate`).
- **Simulate** (iPhone) drives along the route so you can test the band without moving; *Send test* exists on both apps.

The band shows text only (no map) on every firmware. For a real on-wrist navigation screen, see
[BandNav](https://github.com/minhngoc2512/bandnav) (Xiaomi Smart Band 10 + Android) or use an Apple Watch on iPhone.

Inspired by [BandNav](https://github.com/minhngoc2512/bandnav) (written from scratch, no code reused).
Icon table from [Gadgetbridge](https://codeberg.org/Freeyourgadget/Gadgetbridge), hence **AGPL-3.0**.
Map data © OpenStreetMap contributors. Not affiliated with Xiaomi or Google.
