# Shaggy – Group Activity Manager

![Shaggy App Banner](https://shaggy-app.eu/icons/og-image.png)

**Organize • Connect • Engage**

Shaggy is a cross-platform application (Android, iOS, Web) designed to streamline group coordination. Whether it's planning a weekend trip, organizing a sports match, or just deciding where to eat, Shaggy helps groups vote on events, track attendance, and compete on leaderboards.

 **Live Web App:** [shaggy-app.eu](https://shaggy-app.eu)

---

## Key Features

###  **Group Management**
* [cite_start]**Create & Customize:** Create groups with custom names, descriptions, and cover images[cite: 1].
* **Invite System:** Seamless invite links (e.g., `shaggy-app.eu/#/invite/`) that work across web and mobile via Deep Links.
* **Role Management:** Admins can promote/demote members and manage group settings.

### **Event Planning**
* **Detailed Events:** Set location (with map integration), date, time, and rich descriptions.
* **Multi-Platform Images:** Upload event cover photos via Mobile (gallery) or Web (file picker).
* [cite_start]**Edit & Sync:** Real-time updates to event details for all group members[cite: 2].

### ** Voting System**
* [cite_start]**Attendance Voting:** Simple "Yes / No / Maybe" tracking for attendance event[cite: 2].
* **Event Type Voting:** Undecided on what to do? [cite_start]Create an event with multiple options (e.g., "Bowling" vs "Cinema") and let the group vote[cite: 2].

###  **Gamification**
* [cite_start]**Leaderboards:** Earn points for participation and active voting[cite: 1].
* [cite_start]**Ranks:** Track who is the most active member in your group[cite: 1].

---

## Tech Stack

### **Frontend (Mobile & Web)**
* **Framework:** [Flutter](https://flutter.dev/) (Dart)
* **Networking:** `http` package
* **UI/UX:** `Sizer` for responsive design, Custom theming.

### **Backend (API)**
* **Language:** [Go (Golang)](https://go.dev/)
* **Framework:** [Gin Gonic](https://github.com/gin-gonic/gin)
* **Database:** **MySQL**
* **Storage:** **MinIO** (S3 compatible object storage)

---

## Getting Started

Follow these instructions to set up the project locally.

### Prerequisites
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.x+)
* [Go](https://go.dev/dl/) (1.20+)
* **Docker & Docker Compose** (Required for Database and MinIO)

### 1. Infrastructure Setup (Database & Storage)

All necessary configuration files are located in the `setup` folder.

1.  **Start Services:**
    Navigate to the `setup` directory and start the infrastructure containers (MySQL and MinIO):
    ```bash
    cd setup
    docker-compose up -d
    ```

2.  **Initialize Database:**
    * Connect to the running MySQL instance (default port `3306`).
    * **Import the database schemas:** Execute the SQL files located in the `setup` folder (e.g., `event_attendees.sql`) to create the necessary tables.

3.  **Configure MinIO Buckets:**
    * **Windows:** Run the `bucket-set-up.bat` script located in the `setup` folder. This will automatically create the required buckets (`shaggy-images`) and set permissions.
    * **Manual:** Alternatively, access the MinIO console at `http://localhost:9090` and create a public bucket named `shaggy-images`.

### 2. Backend Setup

Navigate to the `go` directory:
```bash
cd go

```

Create a `.env` file(or just rewrite .env.example) with your configuration (ensure credentials match your Docker setup):

```env
DB_HOST=your-db-ip
DB_PORT=your-db-port
DB_USER=USERNAME
DB_PASSWORD=PASSWORD
DB_NAME=shaggy-db

# MINIO
MINIO_ENDPOINT="your-minio-endpoint"
MINIO_ACCESS_KEY="usename"
MINIO_SECRET_KEY="password"
MINIO_BUCKET_NAME="shaggy-images"
MINIO_USE_SSL=false


URL=http://localhost:4295/

```

Run the server:

```bash
go mod download
go run main.go

```

### 3. Frontend Setup

Navigate to the `frontend` directory:

```bash
cd frontend

```

Create a `.env` file (or just rewrite .env.example) in the root of the Flutter project:

```env
API_URL=http://localhost:PORT-FOR-GO


googleWebClientID=googleWebClientID-of-your-project-in-google-console


```

Run the app:

```bash
flutter pub get
flutter run

```

---

## API Endpoints Overview

| Method | Endpoint | Description |
| --- | --- | --- |
| **POST** | `/api/auth/google` | Google Login & Session creation |
| **GET** | `/api/groups` | List user's groups |
| **POST** | `/api/groups` | Create a new group |
| **GET** | `/api/groups/:id/events` | Get events for a specific group |
| **POST** | `/api/events` | Create a new event |
| **POST** | `/api/events/:id/vote` | Cast attendance vote |
| **GET** | `/join/:id` | Public landing page for invites |

---

##  License

Distributed under the MIT License.
