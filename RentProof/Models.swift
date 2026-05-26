import Foundation

struct AppUser: Codable, Identifiable, Equatable {
    let id: String
    var email: String
}

struct RentProofCase: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var address: String = ""
    var moveInDate: Date = Date()
    var lease: LeaseReview = LeaseReview()
    var payments: PaymentChecklist = PaymentChecklist()
    var areas: [WalkthroughArea] = []
    var rentReminder: RentReminder = RentReminder()
}

struct LeaseReview: Codable, Equatable {
    var leaseText: String = ""
    var pdfFileName: String?
    var localPDFPath: String?
    var remotePDFURL: URL?
    var remotePDFPath: String?
    var uploadedAt: Date?
    var reviewedItems: Set<LeaseReviewItem> = []
    var aiNotes: [String: String] = [:]
    var aiSafetyScore: Int?
    var aiSafetySummary: String?
    var aiRiskLevel: String?

    var isComplete: Bool {
        hasPDF && reviewedItems.count == LeaseReviewItem.allCases.count
    }

    var hasPDF: Bool {
        localPDFPath != nil || remotePDFURL != nil || remotePDFPath != nil
    }
}

enum LeaseReviewItem: String, Codable, CaseIterable, Identifiable {
    case securityDeposit = "Security deposit amount"
    case firstMonthRent = "First month rent requirement"
    case rentDueDate = "Rent due date"
    case lateFees = "Late fee rules"
    case utilities = "Utilities responsibility"
    case repairs = "Damage and repair responsibility"
    case cleaningFees = "Cleaning fees"
    case moveOutNotice = "Move-out notice deadline"
    case depositReturn = "Deposit return terms"

    var id: String { rawValue }

    var analysisKey: String {
        switch self {
        case .securityDeposit: "security_deposit"
        case .firstMonthRent: "first_month_rent"
        case .rentDueDate: "rent_due_date"
        case .lateFees: "late_fees"
        case .utilities: "utilities"
        case .repairs: "repairs"
        case .cleaningFees: "cleaning_fees"
        case .moveOutNotice: "move_out_notice"
        case .depositReturn: "deposit_return"
        }
    }

    init?(analysisKey: String) {
        guard let item = Self.allCases.first(where: { $0.analysisKey == analysisKey }) else {
            return nil
        }
        self = item
    }
}

struct PaymentChecklist: Codable, Equatable {
    var securityDepositPaid = false
    var firstMonthRentPaid = false
    var receiptSaved = false
    var keysConfirmed = false

    var completedCount: Int {
        [securityDepositPaid, firstMonthRentPaid, receiptSaved, keysConfirmed].filter(\.self).count
    }

    var totalCount: Int { 4 }
}

struct WalkthroughArea: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var status: AreaStatus = .alright
    var notes: String = ""
    var localVideoPath: String?
    var remoteVideoURL: URL?
    var completedCaptureItems: Set<String> = []
    var createdAt: Date = Date()

    var isComplete: Bool {
        localVideoPath != nil || remoteVideoURL != nil
    }
}

enum AreaStatus: String, Codable, CaseIterable, Identifiable {
    case good = "Good"
    case alright = "Alright"
    case bad = "Bad"

    var id: String { rawValue }
}

enum AreaPreset: String, CaseIterable, Identifiable {
    case bedroom = "Bedroom"
    case bathroom = "Bathroom"
    case kitchen = "Kitchen"
    case livingRoom = "Living room"
    case hallway = "Hallway"
    case entry = "Entry/front door"
    case laundry = "Laundry area"
    case balcony = "Balcony/patio"
    case closet = "Closet/storage"
    case other = "Other"

    var id: String { rawValue }
}

struct RentReminder: Codable, Equatable {
    var isEnabled = false
    var rentAmount: Decimal = 0
    var dueDay = 1
    var reminderDaysBefore = 3
}
