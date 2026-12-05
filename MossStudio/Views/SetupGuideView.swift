import SwiftUI

struct SetupGuideView: View {
    @State private var copied = false
    private let vastLine = "curl -sL https://raw.githubusercontent.com/Bobbykelvin11/moss-image-server/main/run_vast.sh | bash"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Card(title: "How it works", systemImage: "questionmark.circle") {
                        Text("The image model is 27 GB, far too big for an iPhone. You start it on a GPU in the cloud (free or by the hour), and this app sends your prompts to it.")
                        Text("You need a 24 GB GPU for good results (RTX 3090 / 4090). A free 16 GB T4 may work, but slowly and it is untested.")
                            .foregroundStyle(Theme.textDim).font(.subheadline)
                    }
                    Card(title: "Cheapest: Vast.ai (about $0.15 - $0.50 per hour)", systemImage: "dollarsign.circle") {
                        step(1, "Add a few dollars of credit at vast.ai.")
                        step(2, "Rent an RTX 3090 or 4090: disk 80 GB+, RAM 32 GB+, template PyTorch (CUDA 12).")
                        step(3, "Open its Jupyter terminal and paste this line:")
                        Text(vastLine).font(.system(.footnote, design: .monospaced)).padding(10)
                            .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 10)).textSelection(.enabled)
                        Button { UIPasteboard.general.string = vastLine; copied = true } label: {
                            Label(copied ? "Copied" : "Copy the line", systemImage: copied ? "checkmark" : "doc.on.doc")
                        }.buttonStyle(.bordered)
                        step(4, "Wait for the box with your URL and token (first download 5-15 min). Copy the one-tap code.")
                        step(5, "Settings tab: Paste from clipboard, then Test connection.")
                        Banner(text: "STOP BILLING when you finish: in Vast.ai press Stop or Destroy on the instance. Closing the browser does not stop it.", kind: .info)
                        links([("Open Vast.ai", "https://vast.ai"), ("Setup script", "https://github.com/Bobbykelvin11/moss-image-server/blob/main/run_vast.sh")])
                    }
                    Card(title: "Free: Kaggle notebook", systemImage: "gift") {
                        step(1, "Make a Kaggle account and verify your phone (needed for GPU and Internet).")
                        step(2, "Download the notebook from the link below, then in Kaggle: Create > New Notebook > File > Import Notebook.")
                        step(3, "Session options: Accelerator GPU T4 x2, Internet ON. Then Run all.")
                        step(4, "Copy the URL and token from the output. Paste them in Settings.")
                        Banner(text: "About 30 free GPU hours a week, sessions end after about 9 hours. A T4 is slow: use the Small size and 25-30 steps. Press Stop session when done.", kind: .info)
                        links([("Kaggle notebook", "https://github.com/Bobbykelvin11/moss-image-server/blob/main/MossImage_Kaggle.ipynb"), ("Open Kaggle", "https://www.kaggle.com/code")])
                    }
                    Card(title: "Google Colab", systemImage: "cloud") {
                        Text("Free Colab usually runs out of memory for this model. It works on Colab Pro (L4 / A100 / High-RAM).")
                        links([("Open in Colab", "https://colab.research.google.com/github/Bobbykelvin11/moss-image-server/blob/main/MossImage_Colab.ipynb")])
                    }
                    Card(title: "Good to know", systemImage: "lightbulb") {
                        Text("• Tunnel addresses are free but change on every restart.\n• Real generation can take from 20 seconds (4090) to several minutes (T4).\n• The server refuses anything involving minors or real people, and the app does too.\n• Everything is stored only in this app's gallery.")
                            .font(.subheadline).foregroundStyle(Theme.textDim)
                        links([("Server project and full README", "https://github.com/Bobbykelvin11/moss-image-server")])
                    }
                }.padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Setup guide")
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)").font(.caption.bold()).frame(width: 22, height: 22).background(Theme.gradient, in: Circle())
            Text(text).font(.subheadline)
        }
    }

    private func links(_ items: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.1) { item in
                if let url = URL(string: item.1) { Link(destination: url) { Label(item.0, systemImage: "arrow.up.right.square") }.font(.subheadline.weight(.semibold)) }
            }
        }
    }
}
