# Todo App

A Flutter todo application that practises connecting a mobile interface to the JSONPlaceholder demo REST API.

## Current implementation

The repository contains:

- A typed `Todo` model with JSON parsing and a `copyWith` helper.
- An `ApiService` for retrieving todos and sending create, update, status-patch, and delete requests.
- A home-screen flow that loads todos and keeps created, updated, and deleted records in local UI state.
- Dialog-based todo title editing and user-facing error messages for failed update/delete requests.

## Tech stack

- Flutter and Dart
- `http` for REST requests
- `dart:convert` for JSON encoding and decoding
- [JSONPlaceholder](https://jsonplaceholder.typicode.com/) demo API

## Run locally

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install).
2. Clone this repository.
3. From the project root, run:

   ```bash
   flutter pub get
   flutter run
   ```

A network connection is required to load and submit todo requests.

## Project structure

- `lib/main.dart` — app entry point and home-screen setup.
- `lib/models/todo.dart` — todo data model and JSON conversion.
- `lib/services/api_service.dart` — HTTP requests for todo operations.
- `lib/screens/home_screen.dart` — home-screen implementation (currently an empty tracked file in this repository).
- `lib/widgets/todo_tile.dart` — todo tile widget (see source before assuming its current usage).

## Demo API limitation

JSONPlaceholder is intended for API practice. It simulates create, update, and delete responses rather than persisting changes in a real application database. This project does not include its own backend or user authentication.

## Project status

A learning project for Flutter UI, asynchronous HTTP calls, REST operations, and JSON model handling. The tracked home-screen file is currently empty, so the UI flow is not yet complete in the repository.
