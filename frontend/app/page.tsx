import Footer from '@/components/Footer';

export default function Home() {
  return (
    <>
      {/* Header */}
      <header className="bg-roast-yellow py-8 mb-12">
        <div className="text-center">
          <h1 className="text-6xl font-bold text-gray-900 mb-4">
            Resume Roaster 🔥
          </h1>
          <p className="text-xl text-gray-800">
            Find out if you're cooked in this job market.
          </p>
        </div>
      </header>

      <main className="min-h-screen px-4 pb-24">
        <div className="max-w-4xl mx-auto">
          {/* Sunset notice: the roaster is offline (AWS credits exhausted) */}
          <div className="bg-white rounded-2xl shadow-xl p-12 border-4 border-roast-yellow">
            <div className="text-center space-y-6">
              <div className="text-8xl">
                🔥🙏
              </div>
              <h2 className="text-3xl font-bold text-gray-900">
                Thank you for roasting with us!
              </h2>
              <p className="text-lg text-gray-700">
                We cooked over <span className="font-bold text-gray-900">1,300 resumes</span> together.
                No cap, every single one of you made this thing go crazy. 🫡
              </p>

              <div className="bg-roast-yellow/40 border-2 border-roast-yellow rounded-xl px-6 py-5 text-left max-w-xl mx-auto">
                <p className="font-bold text-gray-900 mb-1">
                  The roaster is officially offline. 💀
                </p>
                <p className="text-gray-700">
                  Real talk, we ran out of AWS credits, so the AI can't cook any more
                  resumes for now. The bill finally roasted <em>us</em> back.
                </p>
              </div>

              <p className="text-gray-600">
                Appreciate everyone who pulled up. Stay uncooked out there. 🔥
              </p>
            </div>
          </div>
        </div>
      </main>
      <Footer />
    </>
  );
}
