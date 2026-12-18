#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="464"
SKILL_SLUG="aia-competitor-price-stock-monitor"
REPO_URL="https://github.com/vbc-official/aia-competitor-price-stock-monitor.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Danh sách SKU trọng tâm & URL đối thủ" "Bảng ánh xạ mã SKU nội bộ với đường dẫn trang sản phẩm công khai của 3-5 đối thủ chính."
  printf '  - %s: %s\n' "Quy cách quy đổi đơn vị (Unit Normalization)" "Dung tích/trọng lượng/số lượng mỗi đơn vị bán để tính giá quy đổi chuẩn (ví dụ giá trên 100ml hoặc 1 cái)."
  printf '  - %s: %s\n' "Tần suất quét & Ngưỡng cảnh báo" "Lịch chạy (1-2 lần/ngày) và mức chênh lệch giá kích hoạt cảnh báo (ví dụ đối thủ rẻ hơn > 5% hoặc chuyển trạng thái Hết hàng)."
  printf '  - %s: %s\n' "Kênh nhận báo cáo & Kho lưu lịch sử" "Google Sheets/Database lưu chuỗi thời gian và kênh Slack/Telegram/Email nhận alert."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Bảng ánh xạ SKU nội bộ - URL đối thủ kèm hệ số quy đổi đơn vị chuẩn."
  printf '%s\n' "2. [ ] Module thu thập giá & trạng thái tồn kho có Sanity Check chống lỗi parse."
  printf '%s\n' "3. [ ] Kho lưu lịch sử biến động giá theo ngày (Time-series) và tính Price Index."
  printf '%s\n' "4. [ ] Hệ thống cảnh báo tự động khi đối thủ phá giá hoặc hết hàng SKU trọng tâm."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Chuẩn hóa danh mục ánh xạ SKU và đơn vị quy đổi"
  printf '   - %s\n' "Lập bảng `competitor_sku_map` gồm: internal_sku, competitor_name, public_url, unit_multiplier (hệ số quy đổi), và trạng thái active."
  printf '   - %s\n' "Loại trừ các URL không ổn định hoặc yêu cầu đăng nhập; ưu tiên endpoint dữ liệu có cấu trúc công khai (JSON-LD/Schema.org Product) trên trang."
  printf '%s\n' "2. Thu thập dữ liệu giá và tồn kho lịch sự, ổn định"
  printf '   - %s\n' "Thiết lập lịch quét với độ trễ ngẫu nhiên giữa các request (2-5 giây/request) để không gây tải cho máy chủ đối phương."
  printf '   - %s\n' "Trích xuất đồng thời: giá gốc, giá bán hiện tại, nhãn khuyến mãi, trạng thái còn/hết hàng và thời điểm thu thập (captured_at)."
  printf '%s\n' "3. Chuẩn hóa đơn vị, kiểm tra giá trị bất thường và lưu lịch sử"
  printf '   - %s\n' "Tính đơn giá chuẩn theo công thức chia cho hệ số quy đổi và làm tròn về VNĐ."
  printf '   - %s\n' "Chạy bộ lọc chống nhiễu: nếu giá mới bị lệch > 80% so với hôm qua (do lỗi parse HTML lấy nhầm giá phụ kiện/combo), gắn cờ 'Needs_Verify' thay vì bắn cảnh báo giả."
  printf '%s\n' "4. Phát hiện biến động giá, hết hàng và cơ hội thị trường"
  printf '   - %s\n' "So sánh bản ghi hôm nay với bản ghi hợp lệ gần nhất để phát hiện 3 sự kiện: Đối thủ giảm giá dưới ngưỡng cạnh tranh, Đối thủ tăng giá, hoặc Đối thủ hết hàng (Out of Stock)."
  printf '   - %s\n' "Tổng hợp chỉ số Price Index = (Giá của mình / Giá trung bình đối thủ) * 100 cho từng ngành hàng."
  printf '%s\n' "5. Gửi cảnh báo hành động và cập nhật bảng lịch sử"
  printf '   - %s\n' "Gửi tin nhắn cảnh báo ngay cho Category Manager khi có SKU chủ lực bị phá giá hoặc đối thủ hết hàng (gợi ý tăng bid Ads hoặc đẩy tồn kho)."
  printf '   - %s\n' "Cập nhật biểu đồ lịch sử giá 30 ngày trên Google Sheets/BI để phục vụ họp điều chỉnh giá hàng tuần."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Price_Index = (Our_Effective_Price / Competitor_Effective_Price) * 100 (Index > 100 nghĩa là mình đang bán đắt hơn đối thủ)."
  printf '  * %s\n' "Quy tắc chống nhiễu HTML (Sanity Check): Nếu |Price_New - Price_Prev| / Price_Prev > 0.70, giữ trạng thái Pending Review trước khi ghi nhận biến động chính thức."
  printf '  * %s\n' "Quy tắc tuân thủ thu thập: Không cố gắng vượt qua CAPTCHA hay cơ chế chống bot; nếu trang chặn hoặc đổi cấu trúc, gửi thông báo bảo trì parser."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
