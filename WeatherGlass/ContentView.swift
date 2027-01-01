import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: WeatherStore
    @State private var showSettings = false
    @State private var showSearch = false

    var body: some View {
        ZStack {
            Backdrop(seed: store.forecast == nil ? 0 : 1)
            ScrollView {
                VStack(spacing: 16) {
                    header
                    if let f = store.forecast {
                        currentCard(f)
                        hourlyCard(f)
                        dailyCard(f)
                        aiCard(f)
                    } else {
                        placeholder
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .refreshable { await store.refreshFromLocation() }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { store.start() }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showSearch) { SearchView() }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.place).font(.system(size: 26, weight: .bold, design: .rounded))
                if let f = store.forecast {
                    Text("\(f.timezone) · 更新于 \(Date().formatted(date: .omitted, time: .shortened))")
                        .font(.caption).opacity(0.65)
                }
            }
            Spacer()
            Button { showSearch = true } label: { Image(systemName: "magnifyingglass") }
                .buttonStyle(GlassButton()).tint(.white)
            Button { showSettings = false; showSettings = true } label: { Image(systemName: "gearshape.fill") }
                .buttonStyle(GlassButton()).tint(.white)
        }
        .foregroundStyle(.white)
        .padding(.top, 12)
    }

    private var placeholder: some View {
        GlassCard {
            VStack(spacing: 12) {
                if store.loading {
                    ProgressView().tint(.white)
                    Text("正在取天气…").opacity(0.8)
                } else {
                    Image(systemName: "cloud.sun.rain.fill").font(.system(size: 44))
                    Text(store.errorMessage ?? "还没数据").multilineTextAlignment(.center).opacity(0.8)
                }
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(.white)
            .padding(.vertical, 20)
        }
    }

    private func currentCard(_ f: Forecast) -> some View {
        let kind = WeatherKind(code: f.current.weather_code)
        return GlassCard {
            VStack(spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(Int(f.current.temperature_2m.rounded()))°")
                            .font(.system(size: 74, weight: .thin, design: .rounded))
                        Text(kind.label).font(.title3.weight(.semibold))
                    }
                    Spacer()
                    Image(systemName: kind.symbol)
                        .font(.system(size: 54))
                        .symbolRenderingMode(.multicolor)
                        .shadow(color: .white.opacity(0.22), radius: 12)
                }
                HStack(spacing: 18) {
                    stat("体感", "\(Int(f.current.apparent_temperature.rounded()))°")
                    stat("湿度", "\(Int(f.current.relative_humidity_2m))%")
                    stat("风", "\(Int(f.current.wind_speed_10m)) km/h")
                    stat("降水", "\(String(format: "%.1f", f.current.precipitation)) mm")
                }
            }
            .foregroundStyle(.white)
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.system(.subheadline, design: .rounded).weight(.semibold))
            Text(title).font(.caption2).opacity(0.6)
        }
        .frame(maxWidth: .infinity)
    }

    private func hourlyCard(_ f: Forecast) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("接下来 24 小时").font(.subheadline.weight(.semibold))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(Array(f.hourly.time.prefix(24).enumerated()), id: \.offset) { idx, t in
                            let kind = WeatherKind(code: f.hourly.weather_code[min(idx, f.hourly.weather_code.count - 1)])
                            VStack(spacing: 8) {
                                Text(hourLabel(t)).font(.caption2).opacity(0.65)
                                Image(systemName: kind.symbol).symbolRenderingMode(.multicolor)
                                Text("\(Int(f.hourly.temperature_2m[min(idx, f.hourly.temperature_2m.count - 1)].rounded()))°")
                                    .font(.footnote.weight(.semibold))
                            }
                            .frame(width: 40)
                        }
                    }
                }
            }
            .foregroundStyle(.white)
        }
    }

    private func dailyCard(_ f: Forecast) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("未来 7 天").font(.subheadline.weight(.semibold))
                ForEach(Array(f.daily.time.enumerated()), id: \.offset) { idx, t in
                    let kind = WeatherKind(code: f.daily.weather_code[idx])
                    HStack(spacing: 12) {
                        Text(dayLabel(t)).font(.footnote).frame(width: 54, alignment: .leading)
                        Image(systemName: kind.symbol).symbolRenderingMode(.multicolor).frame(width: 26)
                        Text(kind.label).font(.caption).opacity(0.75).frame(width: 56, alignment: .leading)
                        Spacer()
                        Text("\(Int(f.daily.temperature_2m_min[idx].rounded()))°").opacity(0.55).font(.footnote)
                        Text("\(Int(f.daily.temperature_2m_max[idx].rounded()))°").font(.footnote.weight(.semibold))
                    }
                }
            }
            .foregroundStyle(.white)
        }
    }

    private func aiCard(_ f: Forecast) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("AI 天气助理", systemImage: "sparkles").font(.subheadline.weight(.semibold))
                    Spacer()
                    Button {
                        Task { await store.askAI() }
                    } label: {
                        if store.aiLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text(store.advice.isEmpty ? "问一句" : "换一句")
                        }
                    }
                    .buttonStyle(GlassButton())
                    .tint(.white)
                    .disabled(store.aiLoading)
                }
                switch store.adviceState {
                case .idle:
                    Text("点一下，让 AI 结合今天的天气给你穿衣和出行建议。")
                        .font(.caption).opacity(0.7)
                case .loading:
                    Text("正在想…").font(.footnote).opacity(0.75)
                case .ready:
                    Text(store.advice).font(.body).foregroundStyle(.white)
                case .failed(let msg):
                    Text(msg).font(.caption).foregroundStyle(Color(red: 1, green: 0.55, blue: 0.55))
                }
            }
            .foregroundStyle(.white)
        }
    }

    private func hourLabel(_ iso: String) -> String {
        let parts = iso.split(separator: "T")
        guard parts.count > 1 else { return iso }
        return String(parts[1].prefix(5))
    }

    private func dayLabel(_ iso: String) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        guard let d = fmt.date(from: iso) else { return iso }
        if Calendar.current.isDateInToday(d) { return "今天" }
        if Calendar.current.isDateInTomorrow(d) { return "明天" }
        let out = DateFormatter()
        out.locale = Locale(identifier: "zh_CN")
        out.dateFormat = "EEE"
        return out.string(from: d)
    }
}

struct SearchView: View {
    @EnvironmentObject private var store: WeatherStore
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Backdrop(seed: 2)
                VStack(spacing: 16) {
                    TextField("输入城市名，比如 上海", text: $text)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(14)
                        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                    Button {
                        Task {
                            await store.search(text)
                            dismiss()
                        }
                    } label: {
                        Text("查天气").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GlassButton())
                    .tint(.white)
                    .padding(.horizontal, 20)
                    Spacer()
                }
                .padding(.top, 20)
            }
            .navigationTitle("搜索城市")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }
}
