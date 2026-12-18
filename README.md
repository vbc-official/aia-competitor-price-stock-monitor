# Giám sát biến động giá bán và tình trạng tồn kho đối thủ công khai

> **Nhóm chuyên môn:** AI Agent, Tự động hóa & BI Dữ liệu | **Kho độc lập:** `vbc-official/aia-competitor-price-stock-monitor` | **Giấy phép:** MIT

Thiết kế hệ thống thu thập và theo dõi giá niêm yết, giá khuyến mãi, mã giảm giá và trạng thái còn/hết hàng của đối thủ từ dữ liệu công khai (website, sàn TMĐT), lưu lịch sử biến động theo thời gian và cảnh báo khi đối thủ phá giá hoặc hết hàng SKU chủ lực.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Giám sát biến động giá bán và tình trạng tồn kho đối thủ công khai** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Đội ngũ Category/E-commerce phải mở hàng chục tab trình duyệt mỗi sáng để kiểm tra tay xem đối thủ có đang giảm giá sâu hoặc hết hàng hay không.
- Cần dữ liệu lịch sử biến động giá (Price History) trong 30-90 ngày để ra quyết định điều chỉnh giá bán hoặc tăng ngân sách quảng cáo khi đối thủ hết hàng.
- Doanh nghiệp cần giám sát tuân thủ giá bán lẻ đề nghị (MAP - Minimum Advertised Price) của các đại lý phân phối trên kênh trực tuyến.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `aia-competitor-price-stock-monitor` để thực hiện: Giám sát biến động giá bán và tình trạng tồn kho đối thủ công khai."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Giám sát biến động giá bán và tình trạng tồn kho đối thủ công khai."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Giám sát biến động giá bán và tình trạng tồn kho đối thủ công khai."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Nguyên tắc thu thập dữ liệu công khai có trách nhiệm: tôn trọng robots.txt, giới hạn tần suất truy cập (rate limiting), không vượt tường lửa/CAPTCHA trái phép và không thu thập dữ liệu cá nhân.
- Chuẩn hóa đối chiếu sản phẩm (SKU Matching) theo tên chuẩn, quy cách đóng gói/dung tích (tránh so sánh nhầm lốc 6 lon với thùng 24 lon).
- Phân tích giá thực trả (Effective Price = Giá niêm yết - Giảm giá hiển thị công khai) kèm trạng thái tồn kho.

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Danh sách SKU trọng tâm & URL đối thủ** | Bảng ánh xạ mã SKU nội bộ với đường dẫn trang sản phẩm công khai của 3-5 đối thủ chính. |
| **Quy cách quy đổi đơn vị (Unit Normalization)** | Dung tích/trọng lượng/số lượng mỗi đơn vị bán để tính giá quy đổi chuẩn (ví dụ giá trên 100ml hoặc 1 cái). |
| **Tần suất quét & Ngưỡng cảnh báo** | Lịch chạy (1-2 lần/ngày) và mức chênh lệch giá kích hoạt cảnh báo (ví dụ đối thủ rẻ hơn > 5% hoặc chuyển trạng thái Hết hàng). |
| **Kênh nhận báo cáo & Kho lưu lịch sử** | Google Sheets/Database lưu chuỗi thời gian và kênh Slack/Telegram/Email nhận alert. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Danh sách SKU trọng tâm & URL đối thủ": "<Bảng ánh xạ mã SKU nội bộ với đường dẫn trang sả>",
  "Quy cách quy đổi đơn vị (Unit Normalization)": "<Dung tích/trọng lượng/số lượng mỗi đơn vị bán để>",
  "Tần suất quét & Ngưỡng cảnh báo": "<Lịch chạy (1-2 lần/ngày) và mức chênh lệch giá k>",
  "Kênh nhận báo cáo & Kho lưu lịch sử": "<Google Sheets/Database lưu chuỗi thời gian và kê>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Chuẩn hóa danh mục ánh xạ SKU và đơn vị quy đổi
  - Lập bảng `competitor_sku_map` gồm: internal_sku, competitor_name, public_url, unit_multiplier (hệ số quy đổi), và trạng thái active.
  - Loại trừ các URL không ổn định hoặc yêu cầu đăng nhập; ưu tiên endpoint dữ liệu có cấu trúc công khai (JSON-LD/Schema.org Product) trên trang.

### Bước 2: Thu thập dữ liệu giá và tồn kho lịch sự, ổn định
  - Thiết lập lịch quét với độ trễ ngẫu nhiên giữa các request (2-5 giây/request) để không gây tải cho máy chủ đối phương.
  - Trích xuất đồng thời: giá gốc, giá bán hiện tại, nhãn khuyến mãi, trạng thái còn/hết hàng và thời điểm thu thập (captured_at).

### Bước 3: Chuẩn hóa đơn vị, kiểm tra giá trị bất thường và lưu lịch sử
  - Tính đơn giá chuẩn theo công thức chia cho hệ số quy đổi và làm tròn về VNĐ.
  - Chạy bộ lọc chống nhiễu: nếu giá mới bị lệch > 80% so với hôm qua (do lỗi parse HTML lấy nhầm giá phụ kiện/combo), gắn cờ 'Needs_Verify' thay vì bắn cảnh báo giả.

### Bước 4: Phát hiện biến động giá, hết hàng và cơ hội thị trường
  - So sánh bản ghi hôm nay với bản ghi hợp lệ gần nhất để phát hiện 3 sự kiện: Đối thủ giảm giá dưới ngưỡng cạnh tranh, Đối thủ tăng giá, hoặc Đối thủ hết hàng (Out of Stock).
  - Tổng hợp chỉ số Price Index = (Giá của mình / Giá trung bình đối thủ) * 100 cho từng ngành hàng.

### Bước 5: Gửi cảnh báo hành động và cập nhật bảng lịch sử
  - Gửi tin nhắn cảnh báo ngay cho Category Manager khi có SKU chủ lực bị phá giá hoặc đối thủ hết hàng (gợi ý tăng bid Ads hoặc đẩy tồn kho).
  - Cập nhật biểu đồ lịch sử giá 30 ngày trên Google Sheets/BI để phục vụ họp điều chỉnh giá hàng tuần.

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Price_Index = (Our_Effective_Price / Competitor_Effective_Price) * 100 (Index > 100 nghĩa là mình đang bán đắt hơn đối thủ).
- Quy tắc chống nhiễu HTML (Sanity Check): Nếu |Price_New - Price_Prev| / Price_Prev > 0.70, giữ trạng thái Pending Review trước khi ghi nhận biến động chính thức.
- Quy tắc tuân thủ thu thập: Không cố gắng vượt qua CAPTCHA hay cơ chế chống bot; nếu trang chặn hoặc đổi cấu trúc, gửi thông báo bảo trì parser.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] So sánh nhầm giá của biến thể phụ (ví dụ gói dùng thử 10g hoặc phụ kiện đi kèm) với sản phẩm chính full-size làm báo động giả liên tục.
- [!] Chỉ lưu giá hiện tại mà ghi đè mất giá cũ khiến không thể xem lại lịch sử đối thủ giảm giá vào các dịp sale trước đó.
- [!] Quét quá dày đặc (mỗi 5 phút) khiến IP bị chặn hoàn toàn.

### Checklist đầu ra bắt buộc
- [ ] Bảng ánh xạ SKU nội bộ - URL đối thủ kèm hệ số quy đổi đơn vị chuẩn.
- [ ] Module thu thập giá & trạng thái tồn kho có Sanity Check chống lỗi parse.
- [ ] Kho lưu lịch sử biến động giá theo ngày (Time-series) và tính Price Index.
- [ ] Hệ thống cảnh báo tự động khi đối thủ phá giá hoặc hết hàng SKU trọng tâm.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/aia-competitor-price-stock-monitor.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\aia-competitor-price-stock-monitor` (Windows) hoặc `~/.gemini/config/plugins/aia-competitor-price-stock-monitor` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/aia-competitor-price-stock-monitor/` vào `.agents/skills/aia-competitor-price-stock-monitor` hoặc `.claude/skills/aia-competitor-price-stock-monitor`.

### Cấu trúc tệp trong Repository
```text
aia-competitor-price-stock-monitor/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/aia-competitor-price-stock-monitor/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
