import SwiftUI

struct NewJobSheet: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    var preselectedClient: Client? = nil
    var onCreated: (Job) -> Void

    @State private var clientName: String = ""
    @State private var clientPhone: String = ""
    @State private var clientAddress: String = ""
    @State private var clientEmail: String = ""
    @State private var selectedTrade: TradeCategory = .cleaning
    @State private var initialAreaTitle: String = ""
    @State private var notes: String = ""

    var body: some View {
        NavigationStack {
            Form {
                if !env.clients.isEmpty && preselectedClient == nil {
                    Section(L10n.tr("newJob.recentClients")) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(env.clients) { client in
                                    Button {
                                        applyClient(client)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "person.fill")
                                                .font(.system(size: 12))
                                            Text(client.name)
                                                .font(.system(size: 13, weight: .semibold))
                                        }
                                        .foregroundColor(AppColors.ink)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(Capsule().fill(AppColors.canvas))
                                        .overlay(Capsule().stroke(AppColors.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                Section(L10n.tr("newJob.clientSection")) {
                    TextField(L10n.tr("newJob.clientName"), text: $clientName)
                        .textContentType(.name)
                    TextField(L10n.tr("newJob.phone"), text: $clientPhone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                    TextField(L10n.tr("newJob.address"), text: $clientAddress)
                        .textContentType(.fullStreetAddress)
                    TextField(L10n.tr("newJob.emailOptional"), text: $clientEmail)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                }

                Section(L10n.tr("newJob.tradeSection")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(TradeCategory.allCases) { trade in
                                let selected = selectedTrade == trade
                                Button {
                                    selectedTrade = trade
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: trade.sfSymbolName)
                                        Text(L10n.tr(trade.localizationKey))
                                    }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(selected ? .white : AppColors.ink)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(
                                        Capsule().fill(selected ? AppColors.accent : AppColors.canvas)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(L10n.tr("newJob.firstAreaSection")) {
                    TextField(L10n.tr("newJob.firstAreaPlaceholder"), text: $initialAreaTitle)
                    TextField(L10n.tr("newJob.notesPlaceholder"), text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(L10n.tr("newJob.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("newJob.create")) {
                        create()
                    }
                    .fontWeight(.bold)
                    .disabled(clientName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let client = preselectedClient {
                    applyClient(client)
                }
                if initialAreaTitle.isEmpty {
                    initialAreaTitle = L10n.tr("newJob.defaultArea")
                }
            }
        }
    }

    private func applyClient(_ client: Client) {
        clientName = client.name
        clientPhone = client.phone
        clientAddress = client.address
        clientEmail = client.email
    }

    private func create() {
        let created = env.createJob(
            clientName: clientName,
            clientPhone: clientPhone,
            clientAddress: clientAddress,
            clientEmail: clientEmail,
            trade: selectedTrade,
            initialAreaTitle: initialAreaTitle.isEmpty ? nil : initialAreaTitle,
            notes: notes
        )
        dismiss()
        onCreated(created)
    }
}
