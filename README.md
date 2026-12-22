# Loopomatic - Return Request Processing System

A Rails application that processes return requests through an automated pipeline: keyword classification, rule evaluation, and external API enrichment.

## Overview

This application implements a small slice of an automation platform for handling return requests. It demonstrates:

- **Classification**: Keyword-based categorization of return descriptions and reasons
- **Rule Engine**: Condition matching and action application against stored rules
- **External API Integration**: Country enrichment via the World Bank API and vehicle lookups via the NHTSA API
- **Simple UI**: HTML pages for creating and viewing return requests, plus JSON endpoints
- **Discontinued Models Module**: Business logic for identifying discontinued vehicle models

## Design Pattern

Business logic lives in service objects under `app/services`, so controllers, models, and jobs stay small:

- `AiClient`
- `RuleEvaluator`
- `ExternalApiClient`
- `ReturnRequestProcessor`
- `VehicleModelsClient`
- `DiscontinuedModelsCalculator`
- `HttpClient`

## Tech Stack

- **Rails 8.1** with HTML views and JSON responses
- **PostgreSQL** for persistence
- **Sidekiq + Redis** for background processing
- **Faraday** for outbound HTTP requests
- **RSpec + FactoryBot** for application specs

## Setup Instructions

### Prerequisites

- Ruby 3.4+ (see `.ruby-version`)
- PostgreSQL
- Redis
- Bundler

### Installation

1. Clone the repository

2. Install dependencies:

   ```bash
   bundle install
   ```

3. Start Redis and Sidekiq:

   ```bash
   redis-server
   bundle exec sidekiq -C config/sidekiq.yml
   ```

   To run Rails and Sidekiq together with `Procfile.dev`, install Foreman:

   ```bash
   gem install foreman
   foreman start -f Procfile.dev
   ```

4. Set up the database:

   ```bash
   bin/rails db:create
   bin/rails db:migrate
   bin/rails db:seed
   ```

5. Start the server:

   ```bash
   bin/rails server
   ```

The application will be available at `http://localhost:3000`.

## API Endpoints

### Return Requests

#### POST /return_requests

Create a new return request. The controller responds immediately (HTTP 202 for JSON) while the job runs in the background.

**Request Body:**

```json
{
  "return_request": {
    "order_id": "ORD-1001",
    "customer_id": "CUST-42",
    "order_value_cents": 12999,
    "currency": "EUR",
    "reason": "damaged",
    "description": "The cover is broken and the machine is not turning on.",
    "metadata": {
      "country": "DE",
      "channel": "online_store"
    }
  }
}
```

The HTML form posts the same fields. Metadata can be submitted as a JSON object (API) or as a JSON string (HTML form).

**Response (HTTP 202):**

```json
{
  "return_request": {
    "id": 42,
    "order_id": "ORD-1001",
    "customer_id": "CUST-42",
    "order_value_cents": 12999,
    "currency": "EUR",
    "reason": "damaged",
    "description": "The cover is broken and the machine is not turning on.",
    "decision": "pending",
    "resolution": "none",
    "ai_classification": null,
    "metadata": {
      "country": "DE",
      "channel": "online_store"
    },
    "created_at": "2025-11-29T12:00:00Z",
    "updated_at": "2025-11-29T12:00:00Z"
  },
  "message": "Return request processing has been queued. Check back shortly for AI decision."
}
```

#### GET /return_requests

List all return requests.

#### GET /return_requests/:id

Get details of a specific return request.

### Rules

#### GET /rules

List all rules (ordered by priority).

### Sidekiq Dashboard

`GET /sidekiq` is mounted in development only and shows live queues, processed jobs, and retries.

### Vehicle Models Integration

#### GET /integrations/vehicle_models

Fetch vehicle models for a specific make and year from the NHTSA API.

**Parameters:**

- `make` (required): Vehicle make (e.g., "honda")
- `year` (required): Model year (e.g., 2016)

#### GET /integrations/discontinued_models

Calculate which vehicle models are discontinued based on time-window logic.

**Parameters:**

- `make` (required)
- `from_year` (required)
- `to_year` (required)
- `gap_years` (optional, default 2)

The year range is capped at 20 years to keep outbound API calls bounded.

**Logic:**

- Appears in any year `[from_year, to_year - gap_years]`
- Absent in the last `gap_years` (`[to_year - gap_years + 1, to_year]`)

## Background Jobs & Async Flow

- **Trigger point:** `ReturnRequestsController#create` saves the record and enqueues `ReturnRequestProcessorJob`.
- **Job location:** `app/jobs/return_request_processor_job.rb`. The job loads the record and calls `ReturnRequestProcessor.process` to run classification, rules, and enrichment.
- **Adapter:** Active Job uses Sidekiq in development and production. Redis must be running for jobs to enqueue.
- **Monitoring:** start Sidekiq (`bundle exec sidekiq -C config/sidekiq.yml`) and open `/sidekiq` in development to inspect job status, queues, and retries.

## Architecture

### Processing Pipeline

When a return request is created:

1. **Classification**: `AiClient` classifies the description and reason using phrase matching
2. **Rule Evaluation**: Active rules are evaluated in priority order (lower number = earlier)
3. **External Enrichment**: Country data is fetched from the World Bank API and stored in metadata, along with a simple risk score

### Rule Format

Rules are stored in the database with JSON conditions and actions.

**Conditions:**

```json
{
  "all": [
    { "field": "order_value_cents", "operator": ">", "value": 10000 },
    { "field": "ai_classification.category", "operator": "=", "value": "defect_item" }
  ]
}
```

Supported operators: `=`, `>`, `<`, `>=`, `<=`, `!=`, `includes`, `contains`

Condition fields are limited to an allowlist of return request attributes plus nested keys under `ai_classification` and `metadata`.

**Actions:**

```json
{
  "set_decision": "approved",
  "set_resolution": "refund"
}
```

Matching actions are applied in a single `update!`.

### Classification

`AiClient` currently uses phrase-based classification. Multi-word phrases such as `"not working"` are matched as phrases, so incidental words like `"not"` or `"the"` do not change the category. To swap in a real AI API, replace `AiClient#classify` and supply provider credentials.

## UI

Return request views share partials:

- `_form.html.erb` drives the new page
- `_index_table.html.erb` renders the table and empty state for the index page
- `_detail_table.html.erb` holds the basic info rows on the show page

Screens:

- `GET /return_requests` — list view with a link to details
- `GET /return_requests/new` — create form (posts to `/return_requests`)
- `GET /return_requests/:id` — detail view with classification output, metadata, and decision

## Testing

```bash
bundle exec rspec
bundle exec rubocop
bundle exec brakeman
bundle exec bundler-audit check --update
```

GitHub Actions runs the same checks on push and pull request.

Key specs:

- `spec/models/return_request_spec.rb`
- `spec/models/rule_spec.rb`
- `spec/requests/return_requests_spec.rb`
- `spec/services/ai_client_spec.rb`
- `spec/services/rule_evaluator_spec.rb`
- `spec/services/external_api_client_spec.rb`
- `spec/services/vehicle_models_client_spec.rb`
- `spec/services/discontinued_models_calculator_spec.rb`
- `spec/jobs/return_request_processor_job_spec.rb`

## Controller Helpers

Two concerns keep controllers consistent:

- `Respondable` (JSON helpers and format-aware error responses)
- `ErrorHandling` (validation errors mapped to HTML or JSON)

Both are included in `ApplicationController`.

## Sample Data

Load seed data:

```bash
bin/rails db:seed
```

## Known Limitations

- Classification is keyword-based
- No authentication/authorization
- No pagination on list endpoints
- Vehicle model lookups in the discontinued-models endpoint run inline
- Country enrichment depends on the public World Bank API

## Environment Variables

- `REDIS_URL` — Redis connection for Sidekiq (defaults to `redis://localhost:6379/0`)
- `PGHOST`, `PGUSER`, `PGPASSWORD` — optional PostgreSQL connection settings
- `LOOPOMATIC_DATABASE_PASSWORD` — production database password
- `RAILS_LOG_LEVEL` — production log level

## Postman Collection

Import `postman_collection.json` into Postman to hit the available endpoints (create/list/show return requests, list rules, vehicle/discontinued models) with sample payloads.
