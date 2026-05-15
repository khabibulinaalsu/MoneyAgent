import Foundation

extension Date {
    static func dashboardGreeting(name: String?) -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalizedName = trimmedName.isEmpty ? "пользователь" : trimmedName

        let prefix: String
        switch hour {
        case 6..<12:
            prefix = "Доброе утро"
        case 12..<18:
            prefix = "Добрый день"
        case 18..<24:
            prefix = "Добрый вечер"
        default:
            prefix = "Доброй ночи"
        }

        return "\(prefix), \(normalizedName)"
    }

    static var shortRussianMonthFormatter: DateFormatter {
        makeFormatter(localeIdentifier: "ru_RU", dateFormat: "LLL")
    }

    static func russianMediumDateString(from date: Date) -> String {
        let formatter = makeFormatter(
            localeIdentifier: "ru_RU",
            dateStyle: .medium,
            timeStyle: .none
        )
        return formatter.string(from: date)
    }

    static func posixYMDString(from date: Date) -> String {
        let formatter = makeFormatter(
            localeIdentifier: "en_US_POSIX",
            calendar: Calendar(identifier: .gregorian),
            dateFormat: "yyyy-MM-dd"
        )
        return formatter.string(from: date)
    }

    static func posixYMDDate(from rawValue: String) -> Date? {
        let formatter = makeFormatter(
            localeIdentifier: "en_US_POSIX",
            calendar: Calendar(identifier: .gregorian),
            dateFormat: "yyyy-MM-dd"
        )
        return formatter.date(from: rawValue)
    }

    static func parseQRDate(from rawValue: String) -> Date? {
        let formats = [
            "yyyyMMdd'T'HHmmss",
            "yyyyMMdd'T'HHmm",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd HH:mm",
            "dd.MM.yyyy HH:mm:ss",
            "dd.MM.yyyy HH:mm",
            "yyyyMMddHHmmss",
            "yyyyMMddHHmm"
        ]

        for format in formats {
            let formatter = makeFormatter(
                localeIdentifier: "en_US_POSIX",
                calendar: Calendar(identifier: .gregorian),
                dateFormat: format
            )

            if let date = formatter.date(from: rawValue) {
                return date
            }
        }

        return ISO8601DateFormatter().date(from: rawValue)
    }

    func toString() -> String {
        let calendar = Calendar.current
        let dateString: String
        
        if calendar.isDateInToday(self) {
            dateString = "сегодня"
        } else if calendar.isDateInYesterday(self) {
            dateString = "вчера"
        } else {
            dateString = formattedDateString(calendar: calendar)
        }
        
        return "\(dateString), \(weekdayString()), \(formattedTimeString())"
    }
    
    func toSectionString() -> String {
        let calendar = Calendar.current
        
        if calendar.isDateInToday(self) {
            return "сегодня"
        }
        
        if calendar.isDateInYesterday(self) {
            return "вчера"
        }
        
        return "\(formattedDateString(calendar: calendar)), \(weekdayFullString())"
    }
    
    func toChatSectionString() -> String {
        let calendar = Calendar.current
        
        if calendar.isDateInToday(self) {
            return "сегодня"
        }
        
        if calendar.isDateInYesterday(self) {
            return "вчера"
        }
        
        return formattedDateString(calendar: calendar)
    }
    
    private func formattedDateString(calendar: Calendar) -> String {
        let formatter = Self.makeFormatter(localeIdentifier: "ru_RU")
        
        if calendar.component(.year, from: self) == calendar.component(.year, from: Date()) {
            formatter.dateFormat = "d MMMM"
        } else {
            formatter.dateFormat = "d MMMM yyyy"
        }
        
        return formatter.string(from: self)
    }
    
    private func weekdayString() -> String {
        let formatter = Self.makeFormatter(localeIdentifier: "ru_RU", dateFormat: "EE")
        return formatter.string(from: self).lowercased()
    }
    
    private func weekdayFullString() -> String {
        let formatter = Self.makeFormatter(localeIdentifier: "ru_RU", dateFormat: "EEEE")
        return formatter.string(from: self).lowercased()
    }
    
    func formattedTimeString() -> String {
        let formatter = Self.makeFormatter(localeIdentifier: "ru_RU", dateFormat: "HH:mm")
        return formatter.string(from: self)
    }

    func russianMediumDateString() -> String {
        Self.russianMediumDateString(from: self)
    }

    private static func makeFormatter(
        localeIdentifier: String,
        calendar: Calendar? = nil,
        dateStyle: DateFormatter.Style? = nil,
        timeStyle: DateFormatter.Style? = nil,
        dateFormat: String? = nil
    ) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: localeIdentifier)
        if let calendar {
            formatter.calendar = calendar
        }
        if let dateStyle {
            formatter.dateStyle = dateStyle
        }
        if let timeStyle {
            formatter.timeStyle = timeStyle
        }
        if let dateFormat {
            formatter.dateFormat = dateFormat
        }
        return formatter
    }
}
