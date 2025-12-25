# Vibrant Health (Docse) - Developer Guide

Welcome to the developer documentation for the Vibrant Health application. This guide is designed to help new frontend developers understand the codebase, design system, and key implementation details.

## 1. Project Overview

Vibrant Health is a Flutter-based health tracking application that features a modern, visually appealing UI with glassmorphism effects, animated gradients, and interactive charts.

### Key Technologies
-   **Framework**: Flutter & Dart
-   **Database**: SQLite (`sqflite`)
-   **Charts**: `fl_chart`
-   **Storage**: `sqflite` (Structured Data), `shared_preferences` (Simple Key-Value)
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
    -   **Tracker Icons**: The hydration, medication, cycle, and calories tracker cards use more saturated colors in Light Mode for better visibility:
        -   **Hydration**: Deep Blue (`#1E88E5`) in Light Mode, Bright Blue (`#4FACFE`) in Dark Mode
        -   **Medication**: Deep Purple (`#7E57C2`) in Light Mode, Soft Purple (`#A18CD1`) in Dark Mode
        -   **Cycle**: Deep Pink (`#E91E63`) in Light Mode, Soft Pink (`#FF9A9E`) in Dark Mode
        -   **Calories**: Deep Orange (`#FF6F00`) in Light Mode, Peach (`#FDA085`) in Dark Mode
    -   **Feature Card Icons**: The diet, tips, and exercise feature cards use more vibrant colors in Light Mode for better visibility:
        -   **Diet Plan**: Deep Teal (`#00897B`) in Light Mode, Vibrant Teal (`#4ECDC4`) in Dark Mode
        -   **Health Tips**: Deep Amber (`#FFA000`) in Light Mode, Vibrant Yellow (`#FFD93D`) in Dark Mode
        -   **Exercise**: Deep Orange (`#E65100`) in Light Mode, Vibrant Orange (`#FF8C42`) in Dark Mode

### Typography
-   **Headings**: Poppins (`GoogleFonts.poppins`)
-   **Body**: Inter (`GoogleFonts.inter`)

### UI Patterns

#### Glassmorphism Design
The app employs a consistent glassmorphism effect across multiple UI components for a modern, premium feel.

**Visual Characteristics:**
-   **Blur Effect**: `BackdropFilter` with `ImageFilter.blur(sigmaX: 5, sigmaY: 5)`
-   **Semi-Transparent Backgrounds**: 
    -   Dark mode: `Colors.white.withOpacity(0.05)` (subtle overlay)
    -   Light mode: `Colors.white.withOpacity(0.4)` (frosted glass)
-   **Borders**: `Colors.white.withOpacity(0.2)`, width 1.0px (default via `Border.all`)
-   **Border Radius**: 
    -   **Standard**: 24px (used in Tracker Screens for charts, stats, containers)
    -   **Small**: 20px (used in some smaller cards or buttons)
-   **Shadows**: Subtle shadows used sparingly (e.g., on `TrackerCard` container), but glass containers themselves rely on border/fill contrast.

**Implementation Pattern:**
It is highly recommended to use the `_buildGlassContainer` helper method available in tracker screens to ensure consistency.

```dart
Widget _buildGlassContainer(
  BuildContext context, {
  required Widget child,
  BorderRadius? borderRadius,
}) {
  return ClipRRect(
    borderRadius: borderRadius ?? BorderRadius.circular(24),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withOpacity(0.05)
              : Colors.white.withOpacity(0.4),
          borderRadius: borderRadius ?? BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: child,
      ),
    ),
  );
}
```

**Used In:**
-   `WeightTrackerScreen`: Stats, BMI, Charts
-   `HydrationTrackerScreen`: Stats, Progress, Charts, Quick Add
-   `MenstrualTrackerScreen`: Calendar, Status, Phase Info
-   `MedicationTrackerScreen`: Stats, List Items
-   `AddMedicationScreen`: Inputs, Selectors
-   `CustomBottomNavBar`: Navigation bar at the bottom

**Performance Considerations:**
-   Blur radius reduced to 5px to improve performance while maintaining the frosted look.
-   `ClipRRect` is necessary for the blur to respect the container's rounded corners.

#### Other Design Elements
-   **Animated Gradients**: `AnimatedGradientBackground` creates a soothing, moving background effect using `LinearGradient` and `Alignment` transitions.
-   **Hero Images**: High-quality Unsplash images used in headers (`HomeScreen`, `WeightTrackerScreen`).

## 5. Key Features & Implementation

### A. Weight Tracker Feature
A comprehensive module for tracking weight with persistence and visualization.

1.  **Database (`DatabaseHelper`)**:
    -   **Singleton**: Ensures a single DB connection.
    -   **Tables**: `weight_entries` (id, weight, date) and `preferences` (target_weight, user_name, user_dob, user_sex, user_height).
    -   **Methods**: `addWeight`, `getWeights`, `deleteWeight`, `setTargetWeight`, `setUserName`, `setUserDob`, `setUserSex`, `setUserHeight`.

2.  **Visualization (`WeightTrackerScreen`)**:
    -   **Library**: `fl_chart`.
    -   **Filtering**: Supports Weekly (7d), Monthly (30d), and Yearly (365d) views using `SegmentedButton`.
    -   **X-Axis**: Uses `DateTime` milliseconds for accurate time-based plotting.
    -   **Y-Axis**: Dynamic limits (`min - 30`, `max + 30`) to center the chart.
    -   **History**: Tapping the chart opens `WeightHistoryScreen` to view, add, and delete weight records.

3.  **UI Details**:
    -   **Back Button**: Placed at the end of the `Stack` to ensure high Z-index (clickable).
    -   **Theme Colors**: All chart elements and icons switch colors based on theme brightness.
    -   **BMI Calculator & Insights**:
        -   **Unified Logic**: Decouples "Recommended Weight" from specific weight entries.
        -   **Recommended Weight**: Automatically displayed if the user's height is set, regardless of weight history.
        -   **BMI Display**: Shows BMI, category, and gauge only if relevant weight data exists. Prompts user to add weight if missing.
        -   **Height Prompt**: Shows a specific call-to-action to set height only if it is completely missing from preferences.

4.  **Weight History (`WeightHistoryScreen`)**:
    -   **List View**: Displays all weight records sorted by newest first.
    -   **Crud Operations**: Supports adding new weights and deleting existing ones using `DatabaseHelper`.
    -   **Interactive**: Tapping delete prompts a confirmation dialog.

### B. Trackers Dashboard (`TrackersScreen`)
Displays a grid of health metrics.

1.  **Dynamic Cards (`TrackerCard`)**:
    -   Accepts an optional `chart` widget.
    -   **Layout**: Switches between a standard Icon layout and a Chart layout (Icon top-left, Value top-right, Chart bottom) based on data availability.
    -   **Mini Chart**: Shows a simplified 30-day trend line if >1 weight entry exists.

2.  **State Management**:
    -   Converted to `StatefulWidget` to fetch data on init.
    -   **Auto-Refresh**: Reloads data when returning from `WeightTrackerScreen` to keep the dashboard in sync.

    -   **Auto-Refresh**: Reloads data when returning from `WeightTrackerScreen` to keep the dashboard in sync.

### C. Hydration Tracker Feature
A dedicated module for tracking daily water intake with 7-day history.

1.  **Storage (`HydrationRepository`)**:
    -   **Library**: `shared_preferences`.
    -   **Data Model**:
        -   Daily Intake: Key `hydration_date_YYYY-MM-DD` (Integer in ml).
        -   Goal: Key `hydration_goal` (Integer in ml).
    -   **Logic**: Keeps data for the last 7 days; older data is cleared to maintain performance.

2.  **Visualization (`HydrationTrackerScreen`)**:
    -   **Custom Chart**: Uses a `Row` of `Container`s with calculated heights for a glassmorphic bar chart effect.
    -   **Progress**: Linear progress indicator showing daily achievement.
    -   **Recommendation**: Calculates recommended intake (Weight * 35ml) using weight from `DatabaseHelper`.
    -   **Smart Hints**: Displays a recommendation hint on the main screen. If weight is missing, prompts the user to add it in the Weight Tracker.

3.  **Animation (`WaterGlassWidget`)**:
    -   **CustomPainter**: Draws a glass shape with a semi-transparent texture and reflection.
    -   **Wave Effect**: Uses a sine wave function driven by an `AnimationController` to simulate water movement.
    -   **Integration**: Displayed in the `TrackerCard` on the main dashboard when hydration data is available.

### D. Menstrual Cycle Tracker Feature
A feature-rich tracker for menstrual health with predictive capabilities and custom calendar visualization.

1.  **Database (`DatabaseHelper`)**:
    -   **Table**: `menstrual_cycles` (id, start_date, end_date [nullable]).
    -   **Migration**: Version 3 includes a fix for nullable `end_date`.
    -   **Settings**: Stores `cycle_length` and `bleeding_length` in the `preferences` table.
    -   **Repositories**: `CycleRepository` abstracts database calls and logic. It supports both manual user-defined cycle lengths and calculated averages.

2.  **Logic & Predictions (`MenstrualCycleCalculator`)**:
    -   **Ovulation**: Predicted 14 days before the next expected period (Luteal phase constant).
    -   **Fertile Window**:
        -   **Standard**: 6 days leading up to ovulation.
        -   **Irregular Cycles**: Uses historical data from the last 6 months (requires at least 3 cycles). Logic: `Start = Shortest Cycle - 18`, `End = Longest Cycle - 11`.
    -   **Phases**:
        -   **Menstrual**: Bleeding phase (Days 1 to End of Flow).
        -   **Follicular**: Before ovulation (Days 1-13).
        -   **Ovulation**: Peak fertility (Day 14 approx).
        -   **Luteal**: After ovulation (Day 15-28).
    -   **Smart Averages**: 
        -   Calculates average cycle length using the last 3-6 cycles.
        -   Calculates average bleeding length using the last 3 bleeding cycles.
        -   Defaults to manual setting if provided by the user.

3.  **Visualization (`MenstrualTrackerScreen`)**:
    -   **Custom Calendar**: A built-from-scratch grid view that renders events (Period, Ovulation, Fertile) using specific color tokens (`AppColors.cyclePeriod`, `AppColors.cycleOvulation`).
    -   **Interactive Logging**: 
        -   **Date Selection**: Users can tap any date to select it.
        -   **Smart Actions**: The main action button adapts to the selected date (Log Period / End Period).
        -   **Edit Mode**: "Edit bleeding days" toggles a mode where users can tap dates on the calendar to manually define their bleeding history, which then reconstructs the cycle data in the DB.
    -   **Status Card**: Displays context-aware status relative to the **selected date**:
        -   **Bleeding Days**: Shows "Period: Day X" (1-based index).
        -   **Fertile Phase**: Shows "High chances of pregnancy".
        -   **Ovulation Day**: Shows "Ovulation is expected today".
        -   **Non-Bleeding Days**: Shows "X Days Until Next Period" countdown or "Period Expected" if due today.
        -   **Late**: Shows "X Days Late" if past the predicted start date.

### F. Medication Tracker Feature
A comprehensive medication management system with adherence tracking and reminder capabilities.

1.  **Database (`DatabaseHelper`)**:
    -   **Tables**:
        -   `medications` (id, name, dosage, type, frequency, time, color)
        -   `medication_logs` (id, medication_id, scheduled_date, taken_time, status)
    -   **Migration**: Version 5 includes medication logs table
    -   **Repositories**: `MedicationRepository` abstracts database calls and provides business logic

2.  **Adherence Tracking**:
    -   **Status Types**: 'taken', 'skipped', 'pending'
    -   **Statistics**: Calculates adherence percentage over configurable time periods
    -   **Today's Stats**: Shows completed vs. total medications for current day
    -   **Smart Logging**: Prevents duplicate logs for same medication and date

3.  **Visualization (`MedicationTrackerScreen`)**:
    -   **Hero Image**: Medication-themed header image from Unsplash
    -   **Statistics Cards**: Shows Active meds, Today's completion, and 7-day adherence percentage
    -   **Color-Coded Medications**: Each medication has customizable color for visual identification
    -   **Interactive UI**:
        -   Tap checkbox to mark medication as taken/pending
        -   Swipe to delete for easy removal
        -   Visual indicators (borders, strikethrough) for completion status
    -   **Add Medication Screen (`AddMedicationScreen`)**:
        -   **Premium UI**: Full-page experience with `AnimatedGradientBackground` and glassmorphic inputs.
        -   **Visual Selectors**:
            -   **Type**: Icon-based selector (Pill, Capsule, Liquid, Injection, Drops, Inhaler).
            -   **Color**: Circular color swatches.
        -   **Advanced Frequency Logic**:
            -   **Daily**: Multiple times per day with custom times.
            -   **Weekly**: Specific days of the week selector.
            -   **Monthly**: Calendar view for selecting specific dates.
        -   **Data Storage**: Frequency schedules are serialized as JSON in the `frequency_data` column.
            -   **Daily**: `{"type": "daily", "daily": {"times_per_day": 2, "times": ["08:00", "20:00"]}}`
            -   **Weekly**: `{"type": "weekly", "weekly": {"days": {"Mon": ["08:00"], "Wed": ["09:00"]}}}`
            -   **Monthly**: `{"type": "monthly", "monthly": {"dates": {"1": ["08:00"], "15": ["08:00"]}}}`
    -   **All Medications Page (`AllMedicationsScreen`)**:
        -   **Purpose**: Central hub to view, edit, and delete all registered medications.
        -   **Access**: Tap on the "Active Meds" stat card in the tracker screen.
        -   **Editing**: Reuses `AddMedicationScreen` with pre-filled data. Handled by passing `Map<String, dynamic>? medication` to the constructor.

### G. Home Screen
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
