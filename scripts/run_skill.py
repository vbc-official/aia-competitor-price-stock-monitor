#!/usr/bin/env python3
"""Python runner and input validator for aia-competitor-price-stock-monitor."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "464",
  "slug": "aia-competitor-price-stock-monitor",
  "title": "Giám sát biến động giá bán và tình trạng tồn kho đối thủ công khai",
  "description": "Thiết kế hệ thống thu thập và theo dõi giá niêm yết, giá khuyến mãi, mã giảm giá và trạng thái còn/hết hàng của đối thủ từ dữ liệu công khai (website, sàn TMĐT), lưu lịch sử biến động theo thời gian và cảnh báo khi đối thủ phá giá hoặc hết hàng SKU chủ lực.",
  "category": "AI Agent, Tự động hóa & BI Dữ liệu",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Danh sách SKU trọng tâm & URL đối thủ",
      "detail": "Bảng ánh xạ mã SKU nội bộ với đường dẫn trang sản phẩm công khai của 3-5 đối thủ chính."
    },
    {
      "field": "Quy cách quy đổi đơn vị (Unit Normalization)",
      "detail": "Dung tích/trọng lượng/số lượng mỗi đơn vị bán để tính giá quy đổi chuẩn (ví dụ giá trên 100ml hoặc 1 cái)."
    },
    {
      "field": "Tần suất quét & Ngưỡng cảnh báo",
      "detail": "Lịch chạy (1-2 lần/ngày) và mức chênh lệch giá kích hoạt cảnh báo (ví dụ đối thủ rẻ hơn > 5% hoặc chuyển trạng thái Hết hàng)."
    },
    {
      "field": "Kênh nhận báo cáo & Kho lưu lịch sử",
      "detail": "Google Sheets/Database lưu chuỗi thời gian và kênh Slack/Telegram/Email nhận alert."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Chuẩn hóa danh mục ánh xạ SKU và đơn vị quy đổi",
      "actions": [
        "Lập bảng `competitor_sku_map` gồm: internal_sku, competitor_name, public_url, unit_multiplier (hệ số quy đổi), và trạng thái active.",
        "Loại trừ các URL không ổn định hoặc yêu cầu đăng nhập; ưu tiên endpoint dữ liệu có cấu trúc công khai (JSON-LD/Schema.org Product) trên trang."
      ]
    },
    {
      "stepTitle": "Thu thập dữ liệu giá và tồn kho lịch sự, ổn định",
      "actions": [
        "Thiết lập lịch quét với độ trễ ngẫu nhiên giữa các request (2-5 giây/request) để không gây tải cho máy chủ đối phương.",
        "Trích xuất đồng thời: giá gốc, giá bán hiện tại, nhãn khuyến mãi, trạng thái còn/hết hàng và thời điểm thu thập (captured_at)."
      ]
    },
    {
      "stepTitle": "Chuẩn hóa đơn vị, kiểm tra giá trị bất thường và lưu lịch sử",
      "actions": [
        "Tính đơn giá chuẩn theo công thức chia cho hệ số quy đổi và làm tròn về VNĐ.",
        "Chạy bộ lọc chống nhiễu: nếu giá mới bị lệch > 80% so với hôm qua (do lỗi parse HTML lấy nhầm giá phụ kiện/combo), gắn cờ 'Needs_Verify' thay vì bắn cảnh báo giả."
      ]
    },
    {
      "stepTitle": "Phát hiện biến động giá, hết hàng và cơ hội thị trường",
      "actions": [
        "So sánh bản ghi hôm nay với bản ghi hợp lệ gần nhất để phát hiện 3 sự kiện: Đối thủ giảm giá dưới ngưỡng cạnh tranh, Đối thủ tăng giá, hoặc Đối thủ hết hàng (Out of Stock).",
        "Tổng hợp chỉ số Price Index = (Giá của mình / Giá trung bình đối thủ) * 100 cho từng ngành hàng."
      ]
    },
    {
      "stepTitle": "Gửi cảnh báo hành động và cập nhật bảng lịch sử",
      "actions": [
        "Gửi tin nhắn cảnh báo ngay cho Category Manager khi có SKU chủ lực bị phá giá hoặc đối thủ hết hàng (gợi ý tăng bid Ads hoặc đẩy tồn kho).",
        "Cập nhật biểu đồ lịch sử giá 30 ngày trên Google Sheets/BI để phục vụ họp điều chỉnh giá hàng tuần."
      ]
    }
  ],
  "rules": [
    "Price_Index = (Our_Effective_Price / Competitor_Effective_Price) * 100 (Index > 100 nghĩa là mình đang bán đắt hơn đối thủ).",
    "Quy tắc chống nhiễu HTML (Sanity Check): Nếu |Price_New - Price_Prev| / Price_Prev > 0.70, giữ trạng thái Pending Review trước khi ghi nhận biến động chính thức.",
    "Quy tắc tuân thủ thu thập: Không cố gắng vượt qua CAPTCHA hay cơ chế chống bot; nếu trang chặn hoặc đổi cấu trúc, gửi thông báo bảo trì parser."
  ],
  "pitfalls": [
    "So sánh nhầm giá của biến thể phụ (ví dụ gói dùng thử 10g hoặc phụ kiện đi kèm) với sản phẩm chính full-size làm báo động giả liên tục.",
    "Chỉ lưu giá hiện tại mà ghi đè mất giá cũ khiến không thể xem lại lịch sử đối thủ giảm giá vào các dịp sale trước đó.",
    "Quét quá dày đặc (mỗi 5 phút) khiến IP bị chặn hoàn toàn."
  ],
  "checklist": [
    "Bảng ánh xạ SKU nội bộ - URL đối thủ kèm hệ số quy đổi đơn vị chuẩn.",
    "Module thu thập giá & trạng thái tồn kho có Sanity Check chống lỗi parse.",
    "Kho lưu lịch sử biến động giá theo ngày (Time-series) và tính Price Index.",
    "Hệ thống cảnh báo tự động khi đối thủ phá giá hoặc hết hàng SKU trọng tâm."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
