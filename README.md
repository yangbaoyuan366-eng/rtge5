# GAIABIT PM｜專案管理網站

這個 ZIP 包含四個檔案，可作為 GAIABIT PM 專案管理網站的起始專案。

## 檔案內容

- `index.html`：響應式網站，包含公開進度頁、任務清單、管理者登入與任務 CRUD 介面。
- `supabase_schema.sql`：Supabase 資料表、RLS 權限政策、管理者白名單及初始任務。
- `gaiabit_pm_config.json`：專案名稱與 Supabase 連線設定。
- `README.md`：安裝、設定與部署說明。

## 先在 Supabase 設定資料庫

1. 建立一個 Supabase 專案。
2. 開啟 **SQL Editor**，貼上並執行 `supabase_schema.sql`。
3. 到 **Project Settings → API**，複製 Project URL 與 anon/public key。
4. 編輯 `gaiabit_pm_config.json`，填入：

```json
"supabase": {
  "url": "https://你的專案ID.supabase.co",
  "anon_key": "你的 Supabase anon public key"
}
```

`anon/public key` 可放在前端，但絕對不要放 `service_role` key、資料庫密碼或其他私密金鑰。

## 建立管理者帳號

1. 到 Supabase **Authentication → Users** 建立管理者使用者。
2. 在 SQL Editor 執行以下 SQL，將 Email 換成剛建立的管理者 Email：

```sql
insert into public.pm_admin_allowlist (user_id, email)
select id, email
from auth.users
where lower(email) = lower('admin@example.com')
on conflict (user_id) do nothing;
```

3. 管理者使用該帳號的 Email 與密碼登入網站。
4. 只有白名單管理者能新增、修改及刪除任務。訪客只能讀取公開任務。

## 本機預覽

請不要直接以 `file://` 開啟，因為瀏覽器可能限制讀取 JSON 設定檔。可在此資料夾啟動簡易靜態伺服器：

```bash
python -m http.server 8000
```

再開啟 `http://localhost:8000`。

未填入 Supabase 設定時，網站會顯示內建示範資料；示範資料不會寫入雲端。

## GitHub + Vercel 部署

1. 將這四個檔案放入 GitHub repository 根目錄並推送。
2. 登入 Vercel，選擇 **Add New → Project**，匯入該 repository。
3. Framework Preset 選 **Other**，Build Command 留空，Output Directory 設為 `.`（或留預設）。
4. 部署完成後即可取得網站網址。
5. 更新 `gaiabit_pm_config.json` 後 commit/push，Vercel 會重新部署。

## 安全與注意事項

- SQL 已啟用 Row Level Security (RLS)：公開角色只能讀取任務，管理者白名單才可寫入。
- `is_pm_admin()` 以登入使用者 UID 比對白名單，不信任瀏覽器自行宣稱的管理者狀態。
- 不要把 Supabase `service_role` key 放進 HTML、JSON、GitHub 或任何前端檔案。
- 正式上線前，請確認 Supabase Auth 的 Email/Password 設定、網站網域與登入限制。
- 這是可部署的起始版本；目前沒有附件上傳、多人即時協作、任務留言或通知功能。
