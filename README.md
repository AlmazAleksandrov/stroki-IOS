# Строки для iPhone

Нативная офлайн-версия на SwiftUI для iOS 17+. Каталог PoetryCorpus содержит 16 694 текста, 195 авторов. JSON получен из Android-каталога без изменения идентификаторов. Прогресс хранится в Application Support. Перенос между Android и iOS через «Профиль» → «Сохранить в файл» / «Загрузить из файла». При подтверждении импорта текущие данные заменяются.

## Сборка

На Mac с Xcode 16 или новее установите XcodeGen через Homebrew и выполните в корне проекта

    brew install xcodegen
    xcodegen generate
    open Stroki.xcodeproj

Выберите симулятор iPhone и нажмите Run. Для запуска на своём iPhone выберите Apple ID в Xcode, в Signing & Capabilities задайте Team и уникальный Bundle Identifier. Подключите iPhone, включите режим разработчика и выберите устройство для запуска.

## Проверки

    swiftc Stroki/Models.swift Tests/main.swift -o /tmp/check
    /tmp/check

GitHub Actions проверяет данные и собирает приложение для симулятора и устройства без подписи. Simulator.zip предназначен только для симулятора на Mac.

## Права

Исходный проект [PoetryCorpus](https://github.com/IlyaGusev/PoetryCorpus). Уведомление и лицензия включены в папку Stroki. Права на отдельные произведения нужно проверить до распространения.
