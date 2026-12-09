# ESPOIR TV Backend API — Initial Plan

> Status: planning document. No production backend endpoints are implemented by this document alone. The API contract must be aligned with the actual framework and database already used in this repository before implementation.

## Goals

Build an independent backend for ESPOIR TV so the Android/TV client can load categories, live channels, movies, radio, and user favourites without relying on Orizon's private services.

## Proposed resource groups

| Resource | Proposed route | Purpose |
|---|---|---|
| Health | `GET /api/health` | Verify backend is running |
| Categories | `GET /api/categories` | List active categories |
| Channels | `GET /api/channels` | List channels; support category filter |
| Channel detail | `GET /api/channels/{id}` | Read one channel's public metadata |
| Movies | `GET /api/movies` | List available movie metadata |
| Radio | `GET /api/radio` | List radio stations |
| Favourites | `GET /api/me/favourites` | Read the authenticated user's favourites |
| Add favourite | `PUT /api/me/favourites/{type}/{itemId}` | Add a favourite |
| Remove favourite | `DELETE /api/me/favourites/{type}/{itemId}` | Remove a favourite |

These are proposed ESPOIR TV routes, not existing deployed endpoints.

## Initial response conventions

Successful collection response:

```json
{
  "success": true,
  "data": [],
  "meta": {
    "count": 0
  }
}
```

Error response:

```json
{
  "success": false,
  "error": {
    "code": "INTERNAL_ERROR",
    "message": "Request could not be completed"
  }
}
```

## Suggested data model

### categories
- id
- name
- slug
- icon_url (nullable)
- sort_order
- is_active
- created_at
- updated_at

### channels
- id
- category_id
- name
- description (nullable)
- logo_url (nullable)
- stream_url (only an authorized provider URL; protect private URLs where required)
- stream_type
- country_code (nullable)
- is_active
- sort_order
- created_at
- updated_at

### movies
- id
- title
- description (nullable)
- poster_url (nullable)
- playback_reference (authorized provider reference; do not store DRM secrets in client-readable records)
- is_active
- created_at
- updated_at

### radio_stations
- id
- name
- logo_url (nullable)
- stream_url (authorized source)
- country_code (nullable)
- is_active
- created_at
- updated_at

### user_favourites
- id
- user_id
- item_type
- item_id
- created_at
- Unique constraint: (user_id, item_type, item_id)

## Reliability requirements

- Validate query parameters and request bodies.
- Use pagination for large lists.
- Return consistent JSON errors and appropriate HTTP status codes.
- Cache public catalog responses where appropriate.
- Log server-side failures with request IDs; never log passwords, access tokens, or private stream credentials.
- Use environment variables for secrets; never commit secrets to Git.
- Keep the client-facing API separate from provider integrations.

## Implementation order

1. Inspect this repository's existing framework, entry point, and database.
2. Implement and test `GET /api/health`.
3. Implement categories and channels using seed/test data.
4. Add movies and radio.
5. Add authentication and per-user favourites.
6. Add automated endpoint tests and deployment configuration.

## Acceptance tests for the first milestone

- Health route returns HTTP 200 and JSON `success: true`.
- Categories route returns HTTP 200 and an array, including an empty array when there are no records.
- Channels route returns HTTP 200 and an array.
- Filtering channels by category returns only matching records.
- Invalid category IDs return a clear validation error.
- Backend failures return a consistent JSON error, not an unhandled HTML page.
