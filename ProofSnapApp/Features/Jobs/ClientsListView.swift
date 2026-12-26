import SwiftUI

struct ClientsListView: View {
    @EnvironmentObject private var env: AppEnvironment
    @State private var searchText: String = ""
    @State private var newJobClient: Client? = nil
    @State private var activeJob: Job? = nil

    private var filteredClients: [Client] {
        let trimmed = searchText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        guard !trimmed.isEmpty else { return env.clients }
        return env.clients.filter {
            let n = $0.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            let p = $0.phone.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            let a = $0.address.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            return n.contains(trimmed) || p.contains(trimmed) || a.contains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if env.clients.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "person.2.slash")
                            .font(.system(size: 40))
                            .foregroundColor(AppColors.inkSecondary)
                        Text(L10n.tr("clients.emptyTitle"))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(AppColors.ink)
                        Text(L10n.tr("clients.emptySubtitle"))
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.inkSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 36)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppColors.canvas)
                } else {
                    List {
                        ForEach(filteredClients) { client in
                            let clientJobs = env.jobs(forClientId: client.id)
                            let lifetime = env.store.totalRevenue(forClientId: client.id)
                            NavigationLink(value: client) {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(AppColors.accent.opacity(0.14))
                                            .frame(width: 44, height: 44)
                                        Text(String(client.name.prefix(1)).uppercased())
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundColor(AppColors.accent)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(client.name)
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundColor(AppColors.ink)
                                        if !client.address.isEmpty {
                                            Text(client.address)
                                                .font(.system(size: 13))
                                                .foregroundColor(AppColors.inkSecondary)
                                                .lineLimit(1)
                                        }
                                        HStack(spacing: 8) {
                                            Text(L10n.format("clients.jobCountFormat", clientJobs.count))
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundColor(AppColors.accent)
                                            if lifetime > 0 {
                                                Text("•").foregroundColor(AppColors.border)
                                                Text(ExportFormatting.formatMoney(lifetime, currencyCode: env.brand.defaultCurrencyCode))
                                                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                                                    .foregroundColor(AppColors.verified)
                                            }
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    env.deleteClient(id: client.id)
                                } label: {
                                    Label(L10n.tr("common.delete"), systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(L10n.tr("clients.title"))
            .searchable(text: $searchText, prompt: Text(L10n.tr("clients.searchPlaceholder")))
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client)
            }
            .navigationDestination(for: Job.self) { job in
                JobDetailView(jobID: job.id)
            }
            .navigationDestination(isPresented: Binding(
                get: { activeJob != nil },
                set: { if !$0 { activeJob = nil } }
            )) {
                if let job = activeJob {
                    JobDetailView(jobID: job.id)
                }
            }
            .sheet(item: $newJobClient) { client in
                NewJobSheet(preselectedClient: client) { created in
                    activeJob = created
                }
                .environmentObject(env)
            }
        }
    }
}

struct ClientDetailView: View {
    @EnvironmentObject private var env: AppEnvironment
    let client: Client

    @State private var showingNewJob = false
    @State private var createdJob: Job? = nil

    private var clientJobs: [Job] {
        env.jobs(forClientId: client.id)
    }

    private var lifetimeTotal: Decimal {
        env.store.totalRevenue(forClientId: client.id)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            AppColors.canvas.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Profile & Lifetime Value Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(AppColors.accent.opacity(0.14))
                                    .frame(width: 54, height: 54)
                                Text(String(client.name.prefix(1)).uppercased())
                                    .font(.system(size: 24, weight: .black))
                                    .foregroundColor(AppColors.accent)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(client.name)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(AppColors.ink)
                                if !client.address.isEmpty {
                                    Text(client.address)
                                        .font(.system(size: 13))
                                        .foregroundColor(AppColors.inkSecondary)
                                }
                            }
                            Spacer()
                        }

                        Divider()

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.tr("clients.lifetimeTotal"))
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundColor(AppColors.inkSecondary)
                                Text(ExportFormatting.formatMoney(lifetimeTotal, currencyCode: env.brand.defaultCurrencyCode))
                                    .font(.system(size: 22, weight: .heavy).monospacedDigit())
                                    .foregroundColor(AppColors.verified)
                            }
                            Spacer()
                            Text(L10n.format("clients.jobCountFormat", clientJobs.count))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(AppColors.inkSecondary)
                        }

                        // 1-tap Call / Text / Directions bar
                        HStack(spacing: 8) {
                            if let phoneURL = sanitizedPhoneURL(prefix: "tel://") {
                                Link(destination: phoneURL) {
                                    quickActionLabel(icon: "phone.fill", title: L10n.tr("clients.call"))
                                }
                            }
                            if let smsURL = sanitizedPhoneURL(prefix: "sms:") {
                                Link(destination: smsURL) {
                                    quickActionLabel(icon: "message.fill", title: L10n.tr("clients.text"))
                                }
                            }
                            if let mapURL = mapsURL() {
                                Link(destination: mapURL) {
                                    quickActionLabel(icon: "map.fill", title: L10n.tr("clients.directions"))
                                }
                            }
                        }
                    }
                    .fieldCard()

                    Text(L10n.tr("clients.pastJobs"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(AppColors.ink)

                    ForEach(clientJobs) { job in
                        NavigationLink(value: job) {
                            JobRowCard(job: job, imageStore: env.imageStore)
                        }
                        .buttonStyle(.plain)
                    }

                    Color.clear.frame(height: 92)
                }
                .padding(16)
            }

            Button {
                if env.canCreateNewJobOrShowPaywall() {
                    showingNewJob = true
                }
            } label: {
                Label(L10n.tr("jobs.newJob"), systemImage: "plus.circle.fill")
            }
            .buttonStyle(FieldPrimaryButtonStyle())
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .navigationTitle(client.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: Binding(
            get: { createdJob != nil },
            set: { if !$0 { createdJob = nil } }
        )) {
            if let job = createdJob {
                JobDetailView(jobID: job.id)
            }
        }
        .sheet(isPresented: $showingNewJob) {
            NewJobSheet(preselectedClient: client) { job in
                createdJob = job
            }
            .environmentObject(env)
        }
    }

    private func quickActionLabel(icon: String, title: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 13, weight: .bold))
        .foregroundColor(AppColors.accent)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: "#FFF7ED")))
    }

    private func sanitizedPhoneURL(prefix: String) -> URL? {
        let digits = client.phone.filter { $0.isNumber || $0 == "+" }
        guard !digits.isEmpty else { return nil }
        return URL(string: "\(prefix)\(digits)")
    }

    private func mapsURL() -> URL? {
        let addr = client.address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !addr.isEmpty,
              let encoded = addr.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return nil
        }
        return URL(string: "http://maps.apple.com/?q=\(encoded)")
    }
}
