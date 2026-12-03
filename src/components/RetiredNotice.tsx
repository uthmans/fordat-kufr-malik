import React from 'react';

// The web app could not keep sending a driver's GPS once the page was left, so passengers and drivers now use the phone app.
export const RetiredNotice: React.FC = () => (
  <main className="min-h-[100dvh] w-full flex justify-center bg-slate-100 text-slate-900 px-4 py-12">
    <div className="w-full max-w-lg space-y-8">
      <section lang="ar" dir="rtl" className="rounded-2xl border border-slate-200 bg-white p-6 space-y-3">
        <h1 className="text-xl font-semibold">سرفيس كفر مالك انتقل إلى تطبيق الهاتف</h1>
        <p className="leading-7 text-slate-600">
          لم تعد نسخة المتصفح هذه مستخدمة. أصبح سرفيس كفر مالك تطبيقاً لأجهزة أندرويد وآيفون، حتى يبقى موقع السائق محدّثاً عندما يكون التطبيق في الخلفية.
        </p>
        <p className="leading-7 text-slate-600">التطبيق قيد التجربة مع السائقين حالياً. اسأل سائقك عن طريقة الحصول عليه.</p>
      </section>
      <section lang="en" dir="ltr" className="rounded-2xl border border-slate-200 bg-white p-6 space-y-3">
        <h1 className="text-xl font-semibold">Kufr Malik Transit has moved to the phone app</h1>
        <p className="leading-7 text-slate-600">
          This browser version is no longer in use. Kufr Malik Transit is now an Android and iPhone app, so a driver's location keeps updating while the app is in the background.
        </p>
        <p className="leading-7 text-slate-600">The app is being tested with drivers. Ask your driver how to get it.</p>
      </section>
    </div>
  </main>
);
