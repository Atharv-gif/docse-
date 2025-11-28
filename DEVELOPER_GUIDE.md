# Vibrant Health (Docse) - Developer Guide

Welcome to the developer documentation for the Vibrant Health application. This guide is designed to help new frontend developers understand the codebase, design system, and key implementation details.

## 1. Project Overview

Vibrant Health is a Flutter-based health tracking application that features a modern, visually appealing UI with glassmorphism effects, animated gradients, and interactive charts.

### Key Technologies
-   **Framework**: Flutter & Dart
-   **Database**: SQLite (`sqflite`)
-   **Charts**: `fl_chart`
-   **Animations**: `flutter_animate`, Custom Animations
-   **Typography**: `google_fonts`

## 2. Getting Started

### Prerequisites
-   Flutter SDK (Latest Stable)
-   Dart SDK

### Setup & Running
1.  **Install Dependencies**:
    ```bash
    flutter pub get
    ```
2.  **Run the App**:
    ```bash
    flutter run
    ```

### Desktop Support (Linux/Windows/macOS)
The app uses `sqflite_common_ffi` for SQLite support on desktop platforms.
-   **Initialization**: The database factory is initialized in `lib/main.dart` specifically for desktop platforms to prevent `StateError`.

## 3. Project Structure

```
lib/
├── main.dart                  # Entry point, Theme setup, Desktop DB init
├── screens/                   # Application screens (Pages)
│   ├── home_screen.dart       # Main dashboard with Hero image & gradients
│   ├── trackers_screen.dart   # Grid of health trackers
│   ├── weight_tracker_screen.dart # Detailed weight tracking & charts
│   ├── main_scaffold.dart     # Root scaffold with Bottom Nav Bar
│   ├── health_chat_screen.dart
│   └── options_screen.dart
├── services/                  # Business logic & Data layer
│   └── database_helper.dart   # Singleton for SQLite interactions
├── theme/                     # Design tokens
│   ├── colors.dart            # AppColors palette
│   └── text_styles.dart       # Text style definitions
└── widgets/                   # Reusable UI components
    ├── animated_gradient_background.dart # Custom animated background
    ├── custom_bottom_nav_bar.dart        # Glassmorphic nav bar
    ├── tracker_card.dart                 # Dashboard card widget
    ├── feature_card.dart
    └── horizontal_scroll_card.dart
```

## 4. Design System

### Colors (`lib/theme/colors.dart`)
The app uses a centralized `AppColors` class.
-   **Theme Awareness**: Colors are designed to adapt to Light and Dark modes.
-   **Specific Logic**:
    -   **Weight Tracker**: Uses Mint Green (`#84FAB0`) in Dark Mode and a Darker Green (`#2D9F5D`) in Light Mode for better contrast.

### Typography
-   **Headings**: Poppins (`GoogleFonts.poppins`)
-   **Body**: Inter (`GoogleFonts.inter`)

### UI Patterns
-   **Glassmorphism**: Used in `CustomBottomNavBar` and cards (blur, semi-transparent white/black).
-   **Animated Gradients**: `AnimatedGradientBackground` creates a soothing, moving background effect using `LinearGradient` and `Alignment` transitions.
-   **Hero Images**: High-quality Unsplash images used in headers (`HomeScreen`, `WeightTrackerScreen`).

## 5. Key Features & Implementation

### A. Weight Tracker Feature
A comprehensive module for tracking weight with persistence and visualization.

1.  **Database (`DatabaseHelper`)**:
    -   **Singleton**: Ensures a single DB connection.
    -   **Tables**: `weight_entries` (id, weight, date) and `preferences` (target_weight).
    -   **Methods**: `addWeight`, `getWeights`, `setTargetWeight`.

2.  **Visualization (`WeightTrackerScreen`)**:
    -   **Library**: `fl_chart`.
    -   **Filtering**: Supports Weekly (7d), Monthly (30d), and Yearly (365d) views using `SegmentedButton`.
    -   **X-Axis**: Uses `DateTime` milliseconds for accurate time-based plotting.
    -   **Y-Axis**: Dynamic limits (`min - 30`, `max + 30`) to center the chart.

3.  **UI Details**:
    -   **Back Button**: Placed at the end of the `Stack` to ensure high Z-index (clickable).
    -   **Theme Colors**: All chart elements and icons switch colors based on theme brightness.

### B. Trackers Dashboard (`TrackersScreen`)
Displays a grid of health metrics.

1.  **Dynamic Cards (`TrackerCard`)**:
    -   Accepts an optional `chart` widget.
    -   **Layout**: Switches between a standard Icon layout and a Chart layout (Icon top-left, Value top-right, Chart bottom) based on data availability.
    -   **Mini Chart**: Shows a simplified 30-day trend line if >1 weight entry exists.

2.  **State Management**:
    -   Converted to `StatefulWidget` to fetch data on init.
    -   **Auto-Refresh**: Reloads data when returning from `WeightTrackerScreen` to keep the dashboard in sync.

### C. Home Screen
-   **Slivers**: Uses `CustomScrollView` and `SliverToBoxAdapter` for complex scrolling layouts.
-   **Animation**: Cards animate in using `flutter_animate` (fadeIn, slideX).

## 6. Developer Notes

-   **Adding New Trackers**:
    1.  Add color to `AppColors`.
    2.  Create a new screen (copy `WeightTrackerScreen` pattern).
    3.  Add DB table/methods in `DatabaseHelper`.
    4.  Add `TrackerCard` in `TrackersScreen` and link navigation.

-   **State Management**:
    -   Simple local state (`setState`) is used for screens.
    -   `ValueNotifier` is used in `main.dart` for global Theme switching.

-   **Linting**: The project follows standard Dart linting rules. Ensure no unused imports or variables remain before committing.
