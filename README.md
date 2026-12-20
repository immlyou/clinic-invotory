# 診所庫存 ClinicInventory

給 Chris Yu 三間診所使用的原生 iOS 庫存管理 App：

- 土城齊霖診所（`tucheng-qilin`）
- 新莊波力診所（`xinzhuang-boli`）
- 樹林莊豐如診所（`shulin-zhuang`）

以 SwiftUI 開發，最低支援 iOS 17。資料即時同步到已建置完成的 Supabase 專案，並支援相機條碼掃描、拍照與相簿上傳。

## 用 Xcode 在 iPhone 上執行

1. 用 Xcode 開啟本目錄的 `ClinicInventory.xcodeproj`（不需再安裝 CocoaPods 或 SPM 套件）。
2. 選擇 `ClinicInventory` scheme。
3. 在 Signing & Capabilities 選你的 Apple Developer Team。
4. 用傳輸線接上 iPhone，選該裝置後按 Run。
5. 第一次使用相機或相簿時，請允許系統權限。

若之後改了 `project.yml`，可在專案根目錄執行：

```bash
xcodegen generate
```

專案檔已提交，平常直接開 Xcode 即可。

## 功能

- **庫存**：切換三間分院、總品項 / 低庫存 / 效期警示、搜尋、分類與警示篩選、下拉重新整理、新增品項。
- **掃描**：AVFoundation 掃描 EAN-13、EAN-8、UPC-E、Code 128、Code 39、QR Code、DataMatrix。掃到既有條碼會開啟快速入庫 / 出庫 / 盤點；未知條碼會帶入新增品項。模擬器無相機時可手動輸入條碼。
- **拍照**：新增 / 編輯品項與出入庫都可用 iPhone 相機或相簿，壓縮成 JPEG 後上傳 `inventory-photos`。
- **詳情與異動**：品項完整資料、入庫 / 出庫 / 編輯 / 刪除，以及該品項與全院異動時間軸。
- **設定**：預設操作人員、Supabase 連線測試、URL / Key 覆寫與還原預設。

介面為繁體中文。

## 架構

```
ClinicInventory/
  ClinicInventoryApp.swift      App 進入點
  Models/                       Clinic、Item、Transaction 與 RPC payload
  Services/                     URLSession REST / Storage 客戶端、條碼掃描
  ViewModels/InventoryStore.swift
  Views/                        庫存、掃描、異動、設定與表單
  Support/                      日期、庫存狀態、影像壓縮、設定
ClinicInventoryTests/           XCTest
```

網路層不依賴第三方 SDK，只用 `URLSession` 呼叫 PostgREST、RPC 與 Storage。

連線預設值寫在 `AppConfig`，也可在設定頁用 UserDefaults 覆寫：

- Project URL：`https://oybkjihstdbuqiixgtea.supabase.co`
- Publishable Key：`sb_publishable_jBBHaRRgK-mrysN1WXnz1Q_GdmXMUyV`

這是可放在客戶端的 publishable key，權限由資料列層級安全性（RLS）控管。

## Supabase Schema

Schema 名稱：`inventory`。所有 PostgREST 請求都帶：

- `apikey: <publishable key>`
- `Accept-Profile: inventory`
- 寫入請求另加 `Content-Profile: inventory`
- 需要回傳列時加 `Prefer: return=representation`

### `inventory.clinics`

| 欄位 | 型別 |
| --- | --- |
| id | uuid |
| code | text |
| name | text |
| created_at | timestamptz |

### `inventory.items`

| 欄位 | 型別 |
| --- | --- |
| id | uuid |
| clinic_id | uuid |
| barcode | text，同一診所非空值不可重複 |
| name | text |
| category | text，預設 `耗材` |
| unit | text，預設 `個` |
| quantity | int |
| min_stock | int |
| location | text? |
| lot_number | text? |
| expiry_date | date `YYYY-MM-DD`? |
| supplier | text? |
| photo_path | text? |
| photo_url | text? |
| notes | text? |
| created_at / updated_at | timestamptz |

### `inventory.transactions`

| 欄位 | 型別 |
| --- | --- |
| id | uuid |
| clinic_id | uuid |
| item_id | uuid |
| type | `in` / `out` / `adjust` / `audit` |
| delta | int |
| quantity_after | int |
| lot_number | text? |
| expiry_date | date? |
| photo_path / photo_url | text? |
| operator_name | text? |
| note | text? |
| created_at | timestamptz |

### RPC `record_transaction`

`POST /rest/v1/rpc/record_transaction`

```json
{
  "p_clinic_id": "...",
  "p_item_id": "...",
  "p_type": "in",
  "p_delta": 5,
  "p_lot_number": null,
  "p_expiry_date": "2027-01-15",
  "p_photo_path": null,
  "p_photo_url": null,
  "p_operator_name": "王小明",
  "p_note": "補貨"
}
```

此函式會原子更新品項數量、批號、效期、照片，並寫入一筆異動。

### Storage

Bucket：`inventory-photos`（公開讀取）

上傳：

```
POST /storage/v1/object/inventory-photos/{clinic_id}/{item_id}/{uuid}.jpg
```

公開網址：

```
https://oybkjihstdbuqiixgtea.supabase.co/storage/v1/object/public/inventory-photos/{path}
```

## 權限

`Info.plist`：

- `NSCameraUsageDescription`：用於掃描藥品與耗材條碼，以及拍攝品項與出入庫存證照片
- `NSPhotoLibraryUsageDescription`：用於從相簿選取品項或出入庫照片

## 測試

在已安裝 Xcode 的 Mac 上：

```bash
xcodebuild test \
  -project ClinicInventory.xcodeproj \
  -scheme ClinicInventory \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

單元測試涵蓋 PostgREST header、模型 JSON（含 `YYYY-MM-DD`）以及低庫存 / 效期計算。
