# Document Management System (DMS)

DMS is a document management system we are building as a semester project. Users can register, log in, upload documents and search them. The backend is an ASP.NET Core REST API (.NET 10) with PostgreSQL, the frontend is a React app. After every upload a message is sent to RabbitMQ so the document can be processed by an OCR worker. Once the text is recognized, a GenAI worker creates a short summary of the document with Google Gemini.

## Features

- Register and log in (JWT)
- Upload one or more files at once
- List, search (by name and full-text via Elasticsearch) and delete documents
- Look up users by ID, username or email
- Swagger UI for the API
- Share requests and document permissions are already implemented in the business layer, but not yet available through the API
- Standalone OCR worker using Ghostscript and Tesseract for German, English and handwritten documents
- Two-way messaging queue: OCR request queue and status response queue (Pending, Processing, Done, Failed)
- GenAI worker that summarizes every document with Google Gemini, in the same language as the document
- Original file storage in RustFS (S3-compatible) and full-text search indexing in Elasticsearch

## Tech stack

- Backend: ASP.NET Core, Entity Framework Core (Npgsql), FluentValidation, Mapster, MassTransit
- Database: PostgreSQL 17
- Messaging: RabbitMQ 4
- File Storage: RustFS (S3-compatible object storage)
- Search Engine: Elasticsearch 8 & Kibana
- OCR Engine: Ghostscript & Tesseract OCR (German `deu`, English `eng`, high DPI rasterization for handwriting)
- Frontend: React 19 with TypeScript, Vite, Tailwind CSS and React Router, served by nginx
- Tests: NUnit, Moq, MockQueryable
- CI: GitHub Actions

Everything runs in Docker Compose.

## Architecture

The backend is split into decoupled layers and microservices. Each project only knows about the layer below it.

- `DMS.Web` is the React frontend. nginx serves it and forwards everything under `/api/*` to the API.
- `DMS.API` contains the controllers, JWT authentication, a validation filter, the global exception handler, and the response queue consumers (`OcrResponseConsumer`, `SummaryResponseConsumer`).
- `DMS.OCR` is an independent worker service that consumes OCR processing requests from RabbitMQ, downloads PDFs from RustFS, performs OCR using Ghostscript and Tesseract (supporting German, English, and handwritten files), saves the result into Elasticsearch, and reports processing and completion status back to the API via a dedicated response queue.
- `DMS.GenAI` is an independent worker service that consumes summary requests from RabbitMQ, sends the OCR text to Google Gemini and reports the summary back to the API via a dedicated response queue. It does not need access to the database, RustFS or Elasticsearch.
- `DMS.Business` contains the services (`DocumentService`, `UserService`, `ShareRequestService`, `UserDocumentService`) and the `UnitOfWork`.
- `DMS.Business.Models` holds the DTOs, validators, Mapster config, and the messaging contracts (`ProcessOcrDocument`, `OcrDocumentResponse`, `GenerateDocumentSummary`, `DocumentSummaryResponse`).
- `DMS.Storage` encapsulates object storage via RustFS (S3 API).
- `DMS.ELK` encapsulates indexing and full-text search via Elasticsearch.
- `DMS.DAL` holds the `DmsDbContext`, the entities, the EF Core configurations, and the migrations.
- `DMS.API.Test`, `DMS.Business.Test`, `DMS.DAL.Test`, `DMS.OCR.Test`, and `DMS.GenAI.Test` are the test projects.

```mermaid
flowchart LR
    Browser --> Web["DMS.Web (nginx + React)"]
    Web -- "/api/*" --> API[DMS.API]
    API --> Business[DMS.Business]
    Business --> DAL[DMS.DAL]
    DAL --> DB[(PostgreSQL)]
    API -- "upload / download" --> RustFS[(RustFS)]
    API -- "publish (ProcessOcrDocument)" --> MQ[[RabbitMQ]]
    MQ -- "ocr-process-queue" --> OCR[DMS.OCR]
    OCR -- "fetch original PDF" --> RustFS
    OCR -- "index extracted text" --> ES[(Elasticsearch)]
    OCR -- "publish status (OcrDocumentResponse)" --> MQ
    MQ -- "ocr-response-queue" --> API
    API -- "publish (GenerateDocumentSummary)" --> MQ
    MQ -- "genai-process-queue" --> GenAI[DMS.GenAI]
    GenAI -- "prompt" --> Gemini([Google Gemini])
    GenAI -- "publish summary (DocumentSummaryResponse)" --> MQ
    MQ -- "genai-response-queue" --> API
```

A typical request goes like this: the controller gets a DTO, the `ValidationFilter` validates it, the service does the actual work on the entities and at the end `UnitOfWork.SaveChangesAsync()` saves everything in one go. The result is mapped back to a DTO with Mapster. If something goes wrong, the service throws an exception and the `GlobalExceptionHandler` turns it into a `ProblemDetails` response.

### Database

```mermaid
erDiagram
    USER ||--o{ USER_DOCUMENT : has
    DOCUMENT ||--o{ USER_DOCUMENT : "accessed by"
    USER ||--o{ SHARE_REQUEST : owns
    USER ||--o{ SHARE_REQUEST : receives
    DOCUMENT ||--o{ SHARE_REQUEST : "shared in"
```

`UserDocument` is the join table between users and documents and stores the permission (`Owner` or `User`). We designed the schema in drawSQL (`drawSQL-pgsql-export-2026-09-24.sql`). The database itself is managed with EF Core migrations (`DMS.DAL/Migrations`), which the API applies automatically on startup. To add a migration run `dotnet tool restore` once and then `dotnet ef migrations add <Name> --project DMS.DAL`.

### Upload & OCR Flow

```mermaid
sequenceDiagram
    actor U as User
    participant A as DocumentController
    participant S as DocumentService
    participant R as RustFS
    participant Q as RabbitMQ
    participant W as DMS.OCR
    participant ES as Elasticsearch
    participant C as OcrResponseConsumer (API)

    U->>A: POST /Document/upload
    loop each file
        A->>S: AddForOwnerAsync
        A->>R: UploadAsync (store original PDF)
        A->>Q: publish ProcessOcrDocument
    end
    A->>A: SaveChangesAsync
    A-->>U: list of DocumentDto (Status: Pending)

    Q->>W: consume ProcessOcrDocument (ocr-process-queue)
    W->>Q: publish OcrDocumentResponse (Status: Processing)
    Q->>C: consume OcrDocumentResponse -> Update Document.OcrStatus = Processing
    W->>R: DownloadAsync (fetch original PDF)
    W->>W: Run Ghostscript + Tesseract OCR (deu+eng, 300 DPI)
    W->>ES: IndexAsync (store OCR text in Elasticsearch)
    W->>Q: publish OcrDocumentResponse (Status: Done, ExtractedText)
    Q->>C: consume OcrDocumentResponse -> Update Document.OcrStatus = Done
```

### Summary Flow (GenAI)

```mermaid
sequenceDiagram
    participant C as OcrResponseConsumer (API)
    participant Q as RabbitMQ
    participant G as DMS.GenAI
    participant AI as Google Gemini
    participant S as SummaryResponseConsumer (API)

    C->>C: OcrStatus = Done, SummaryStatus = Pending (saved first)
    C->>Q: publish GenerateDocumentSummary (ExtractedText)
    Q->>G: consume GenerateDocumentSummary (genai-process-queue)
    G->>Q: publish DocumentSummaryResponse (Status: Processing)
    G->>AI: generateContent (summarize in the document's language)
    AI-->>G: summary
    G->>Q: publish DocumentSummaryResponse (Status: Done, Summary)
    Q->>S: consume DocumentSummaryResponse -> Update Document.Summary / SummaryStatus
```

## Design decisions

We use DTOs in the API and never return entities directly. That way things like the password hash or the internal IDs never end up in a response.

Every entity has an internal `int Id` for the database and a `Guid EntityId` (UUID v7) that is used to the outside. At first we only had int IDs, but they are easy to guess (`/Document/1`, `/Document/2`, ...), so we switched to GUIDs. Version 7 is time based, which works better for indexes than random GUIDs.

The Unit of Work makes sure that, for example, a multi-file upload is saved in a single transaction instead of one save per file.

Validation is done with FluentValidation. A global filter runs the validators before the controller action, so the controllers stay small.

For errors there is one global exception handler. The services just throw exceptions and the handler maps them to status codes:

- `ValidationException` and `ArgumentException` → 400
- `UnauthorizedAccessException` → 401
- `KeyNotFoundException` → 404
- everything else → 500

Login uses JWT because the frontend is a separate app and we didn't want server-side sessions. Passwords are hashed with PBKDF2 (SHA-256, 600,000 iterations) from the .NET crypto library, so no extra package was needed. The hash has a version prefix, which means we can change the parameters later and old hashes get updated on the next login.

OCR is compute-heavy, so it is detached into its own independent C# service (`DMS.OCR`) that runs outside the API. A dedicated request queue (`ocr-process-queue`) feeds incoming jobs to the worker, and a dedicated response queue (`ocr-response-queue`) informs the API when processing begins (`Processing`), succeeds (`Done`), or fails (`Failed`).

The summary step follows the same pattern with its own worker (`DMS.GenAI`) and queues (`genai-process-queue`, `genai-response-queue`). The API starts it, not the OCR worker: the `OcrResponseConsumer` first saves `OcrStatus = Done` and only then requests the summary, so the workers stay independent of each other and the API is the only place that coordinates the flow. Gemini is called through its REST API with a plain `HttpClient`; transient errors (HTTP 429/5xx) are retried a few times before the summary is marked as `Failed`.

Because nginx proxies `/api` to the backend, frontend and API run under the same origin and we don't need any CORS setup.

Configuration like connection strings and passwords is passed in through env files and is not committed to the repo.

## Getting started

You need Docker and Docker Compose. If you want to run it without Docker, you need the .NET 10 SDK, Node.js 24, Ghostscript, Tesseract OCR and a PostgreSQL 17 instance.

### Env file

Copy [`.env.example`](.env.example) and create a `.env.local` in the root folder:

```ini
COMPOSE_FILE=local-compose.yml
POSTGRES_DB=dms
POSTGRES_USER=dms
POSTGRES_PASSWORD=dms_password
ASPNETCORE_ENVIRONMENT=Development
ConnectionStrings__DefaultConnection=Host=db;Port=5432;Database=dms;Username=dms;Password=dms_password
RABBITMQ_DEFAULT_USER=rabbitmq
RABBITMQ_DEFAULT_PASS=rabbitmq_password
ConnectionStrings__RabbitMq=amqp://rabbitmq:rabbitmq_password@rabbitmq:5672
Gemini__ApiKey=<your Google AI Studio API key>
```

The Gemini model can be changed with `Gemini__Model` (default `gemini-3.8-flash`).

`local-compose.yml` reads `.env.local`, `docker-compose.yml` reads `.env`.

### Start

```bash
docker compose -f local-compose.yml up --build
```

Add `-d` if you want it to run in the background.

After that the following is available:

| Service | URL / Port |
|---|---|
| Web UI | http://localhost |
| API | http://localhost:8080 |
| Swagger UI (Development only) | http://localhost:8080/swagger |
| PostgreSQL | localhost:5432 |
| RabbitMQ | localhost:5672 |
| RabbitMQ Management | http://localhost:15672 |
| RustFS Console | http://localhost:9001 |
| Elasticsearch | http://localhost:9200 |
| Kibana | http://localhost:5601 |

### Stop / reset

```bash
docker compose -f local-compose.yml down      # stop
docker compose -f local-compose.yml down -v   # stop and delete the database volume
```

After `down -v` the schema is created again by the EF Core migrations on the next start of the API.

### Endpoints

| Method | Route | Login needed |
|---|---|---|
| POST | `/User/register` | no |
| POST | `/User/login` | no |
| GET | `/User/me` | yes |
| GET | `/User`, `/User/{id}` | yes |
| GET | `/User/by-username/{username}`, `/User/by-email/{email}` | yes |
| POST | `/Document/upload` | yes |
| GET | `/Document`, `/Document/{id}` | yes |
| GET | `/Document/search` | yes |
| DELETE | `/Document/{id}` | yes |

The full spec is in [`DMS.API/api-spec.yaml`](DMS.API/api-spec.yaml). The Postman collection [`DMS.postman_collection.json`](DMS.postman_collection.json) tests the API with four user stories, see [Testing](#testing).

## Testing

We mainly write unit tests with NUnit. Dependencies are mocked with Moq. To mock the EF Core `DbSet`s (including async queries) we use MockQueryable, so the tests don't need a real database.

There is one test project per layer:

- `DMS.API.Test` tests the `DocumentController`, `UserController`, `OcrResponseConsumer`, and `SummaryResponseConsumer`.
- `DMS.Business.Test` tests the services and their rules, for example that you can't share a document with yourself, that a user can't get access to the same document twice, or that an error is thrown for unknown users.
- `DMS.Business.Test/DtoValidatorTests` checks the validators with valid and invalid input.
- `DMS.OCR.Test` tests `OcrWorkerConsumer` (message processing, S3 download, Elasticsearch indexing, and response queue publishing) and `GhostscriptTesseractOcrService`.
- `DMS.GenAI.Test` tests `GenAiWorkerConsumer` (status messages) and `GeminiSummaryService` (request format, response parsing, retries) with a fake `HttpMessageHandler`, so no real Gemini calls are made.
- `DMS.DAL.Test` exists for data access layer tests.

Run all tests with:

```bash
dotnet test DMS.slnx
```

### Postman collection

[`DMS.postman_collection.json`](DMS.postman_collection.json) contains integration tests for four user stories. Each folder is one user story and runs on its own, because it registers its own users:

1. **Register and log in:** register, log in, get the own user
2. **Upload and retrieve a document:** upload a PDF, see it in the list, wait for OCR, download it
3. **Search documents:** upload a PDF, wait for OCR, find it by a word from its content
4. **Share a document:** the owner shares a document, the receiver accepts and sees it

The uploads use [`postman/Exercise_CID2_testdatei.pdf`](postman/Exercise_CID2_testdatei.pdf). The GenAI summary is not tested.

To run it:

1. Start the stack with `docker compose -f local-compose.yml up --build`.
2. In Postman go to Settings → General → Working directory and choose the repository root, so the PDF is found.
3. Import the collection and run it in the Collection Runner. The "Wait for OCR" request repeats itself until OCR is done, which only works in the Runner.

It can also be run from the terminal with Newman:

```bash
npx newman run DMS.postman_collection.json --working-dir .
```

Besides that we test the API by hand with Swagger and click through the web UI.

The CI pipeline ([`.github/workflows/ci.yaml`](.github/workflows/ci.yaml)) runs on every push and pull request to `main`. It builds the backend and runs the tests, and in a second job it builds the frontend. The `ci-complete` job only passes when both jobs passed, so we only need one required check in the branch protection rules.

## Lessons learned

- Switching from int IDs to GUIDs late in the project meant changing controllers, services, DTOs and tests at the same time. Next time we would decide this at the start.
- At the beginning, config and secrets were spread between `appsettings` and the compose file. With the env files it's now in one place and it's clear what is local and what isn't.
- Mocking EF Core is harder than expected. Async LINQ queries didn't work with plain Moq, we needed MockQueryable for that.
- Without a health check in Docker Compose the API sometimes started before RabbitMQ or Postgres were ready and crashed.
- Small feature branches with pull requests worked well for us. Reviews were faster and we had fewer merge conflicts.
- The CI caught a few broken builds and failing tests before they ended up on `main`.

## Tracked work

We work with feature branches and merge everything into `main` through pull requests once the CI is green.

Our team's hours spent:
- Birdi Rohit: ~39
- Kainz Leopold: ~41
- Mikulovic Luka: ~45


What has been done so far:

- Docker Compose setup and env example (#8)
- Test projects (#9)
- CI pipeline (#10)
- DAL and Unit of Work (#11)
- DTOs and mapping (#12)
- Controllers, services and Postman collection (#13, #14)
- Unit tests for API, Business and DAL (#15)
- First frontend design (#22)
- DTO validation and GUIDs instead of int IDs (#23)
- JWT authentication with login/register in the frontend (#24)
- Logging, dashboard improvements and more tests (#25)
- Exception handling, frontend and business layer changes (#26)
- RabbitMQ/MassTransit for OCR, env files, frontend build in CI (#28)
- Standalone `DMS.OCR` project with Ghostscript + Tesseract OCR, RustFS integration, Elasticsearch indexing, and two-way queue status updates (#29)

Still open:

- share requests in the API and the UI
- frontend tests and the test step in the CI
- tests for `DMS.DAL.Test`
