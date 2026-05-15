# ☕ Katinat Coffee & Tea House - Smart E-Commerce & AI Assistant App

A comprehensive, full-stack mobile application built for the Katinat Coffee & Tea House chain. This project is not just a standard e-commerce app; it demonstrates the implementation of a modern software architecture, real-time NoSQL database management, and an advanced **Agentic AI Assistant** capable of autonomous task execution.

## 🌟 Comprehensive Features

### 📱 For Customers (User App)
* **Agentic AI Assistant (Katty):** Powered by Google Gemini 2.5 Flash. Katty goes beyond simple Q&A. By analyzing real-time data (Menu, Vouchers, Branches) and the user's specific "Favorites" list, Katty can make personalized recommendations and **autonomously place orders** directly into the Firestore database via intent recognition and hidden triggers.
* **Real-time Order Tracking & Notifications:** Users can track their order lifecycle (Processing -> Preparing -> Delivering -> Delivered -> Canceled). Integrated with Firebase Cloud Messaging (FCM) and `flutter_local_notifications` for live push alerts.
* **Dynamic Menu & Advanced Customization:** Browse products by categories (New, Best Seller, Coffee, Milk Tea, etc.). Highly customizable cart system allowing users to adjust Size, Sugar level, Ice level, and add specific notes for the barista.
* **Favorites System:** Users can easily toggle the heart icon to save their favorite drinks, which dynamically updates the AI's recommendation algorithm.
* **Store Locator & QR Scanner:** View all Katinat branch locations and utilize QR code scanning features.
* **Interactive UI/UX & Reviews:** Features floating DraggableScrollableSheet for menus, modern floating dialogs for App Ratings, individual product review streams, and smooth Lottie animations.

### 💻 For Management (Admin Dashboard)
* **Real-time Order Management:** Admins receive live updates of incoming orders. They can instantly view detailed order information including specific customizations (e.g., 50% sugar, No ice), customer details, delivery address, and payment method (Cash/ZaloPay).
* **Order Status Control:** Simple dropdown interface to transition orders through various states, instantly triggering notifications on the customer's device.
* **Product CRUD Operations:** Full control over the digital menu. Admins can Add, Edit, or Delete products. The system supports direct image rendering via network URLs, eliminating the need for manual asset management.
* **Revenue Statistics:** Visual charts and metrics to track daily/monthly sales performance *(Updating)*.

## 🛠️ Technology Stack & Architecture

### 1. Languages & Frameworks
* **Language:** Dart
* **Framework:** Flutter (Cross-platform UI toolkit)

### 2. Database & Backend (BaaS)
* **Database:** Firebase Cloud Firestore (Real-time NoSQL Document Database). The schema is highly normalized, utilizing sub-collections (e.g., `users/{userId}/orders` and `products/{productId}/reviews`) for optimal read/write performance.
* **Authentication:** Firebase Authentication (User identity management).
* **Cloud Messaging:** Firebase Cloud Messaging (FCM) for remote push notifications.

### 3. Artificial Intelligence
* **AI Model:** Google Generative AI (Gemini 2.5 Flash SDK).
* **Implementation:** Context-aware prompt engineering, dynamic context injection (injecting real-time Firestore data into the AI's system instructions), and Regex-based intent parsing for automated order execution.

### 4. Key Flutter Packages
* `cloud_firestore`, `firebase_auth`, `firebase_core`, `firebase_messaging` (Firebase suite)
* `google_generative_ai` (AI Integration)
* `flutter_local_notifications` (Background/Foreground alerts)
* `cached_network_image` (Image caching for performance optimization)
* `carousel_slider` (Banner UI)
* `lottie` (Vector animations)
* `intl` (Currency and Date formatting)

## 📸 Screenshots

<p align="center">
  <img src="https://github.com/user-attachments/assets/6ff9032e-6558-48f6-97f8-8ee88c1f8d1d" width="200"/>
  <img src="https://github.com/user-attachments/assets/bca2ba61-8dfa-4890-9f25-89269540cf56" width="200"/>
  <img src="https://github.com/user-attachments/assets/c66a2048-c5db-4c88-95d2-8d028f97f641" width="200"/>
  <img src="https://github.com/user-attachments/assets/30383faa-4fe2-46d0-9906-eeccbc3681cc" width="200"/>
</p>

<p align="center">
  <img src="https://github.com/user-attachments/assets/b78cb9d9-6358-40b1-bd6a-4657941a9e46" width="200"/>
  <img src="https://github.com/user-attachments/assets/ab49ff08-8ca8-4eca-b538-00f386a988c7" width="200"/>
  <img src="https://github.com/user-attachments/assets/2ab098aa-9ad3-42f8-891b-56ff859849b5" width="200"/>
</p>

## 🚀 Getting Started

To run this project locally:

1. Clone the repository:
   ```bash
   git clone [https://github.com/Turtlemylove2602/katinat-flutter-app.git](https://github.com/Turtlemylove2602/katinat-flutter-app.git)
