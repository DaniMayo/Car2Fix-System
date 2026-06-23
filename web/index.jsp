<%-- 
    Document   : index
    Created on : 20 Jan 2026, 2:32:16 PM
    Author     : Danish
--%>

<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Car2Fix - Expert Car Care</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;600;700&display=swap" rel="stylesheet">
    <script>
        tailwind.config = {
            theme: {
                extend: {
                    fontFamily: {
                        sans: ['Inter', 'sans-serif']
                    },
                    colors: {
                        brand: {
                            blue: '#0F172A',
                            light: '#3B82F6',
                            accent: '#F97316'
                        }
                    }
                }
            }
        };
    </script>
</head>
<body class="bg-gray-50 text-gray-800 font-sans">
    <nav class="bg-white shadow-md fixed w-full z-50">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div class="flex justify-between h-20">
                <div class="flex-shrink-0 flex items-center">
                    <a href="${pageContext.request.contextPath}/index.jsp" class="flex items-center gap-2">
                        <i class="fa-solid fa-wrench text-brand-light text-2xl"></i>
                        <span class="font-bold text-2xl text-brand-blue tracking-tight">Car2Fix</span>
                    </a>
                </div>

                <div class="hidden md:flex items-center space-x-8">
                    <a href="${pageContext.request.contextPath}/index.jsp" class="text-gray-600 hover:text-brand-light font-medium transition">Home</a>
                    <a href="#services" class="text-gray-600 hover:text-brand-light font-medium transition">Our Services</a>
                    <a href="#contact" class="text-gray-600 hover:text-brand-light font-medium transition">Contact Us</a>
                </div>

                <div class="hidden md:flex items-center space-x-4">
                    <a href="${pageContext.request.contextPath}/customer/login.jsp" class="text-brand-blue font-medium hover:underline">Sign In / Register</a>
                    <a href="${pageContext.request.contextPath}/customer/login.jsp" class="bg-brand-accent hover:bg-orange-600 text-white px-5 py-2.5 rounded-lg font-semibold shadow-lg transition transform hover:-translate-y-0.5">
                        Book Appointment
                    </a>
                </div>

                <div class="flex items-center md:hidden">
                    <a href="${pageContext.request.contextPath}/customer/login.jsp" class="text-gray-600 hover:text-gray-900 focus:outline-none">
                        <i class="fa-solid fa-bars text-2xl"></i>
                    </a>
                </div>
            </div>
        </div>
    </nav>

    <header class="relative bg-brand-blue min-h-[600px] flex items-center justify-center text-white pt-20">
        <div class="absolute inset-0 bg-[url('https://images.unsplash.com/photo-1625047509168-a7026f36de04?q=80&w=2000&auto=format&fit=crop')] bg-cover bg-center opacity-30"></div>

        <div class="relative z-10 text-center px-4 max-w-4xl mx-auto">
            <h1 class="text-4xl md:text-6xl font-extrabold tracking-tight mb-6">
                Expert Car Care at <span class="text-brand-light">Your Fingertips.</span>
            </h1>
            <p class="text-lg md:text-xl text-gray-300 mb-10 max-w-2xl mx-auto">
                Manage your vehicle's service history, track repairs, and book appointments in seconds. Professional service, transparent pricing.
            </p>
        </div>
    </header>

    <section id="services" class="py-20 bg-white">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div class="text-center mb-16">
                <h2 class="text-3xl font-bold text-brand-blue mb-4">Why Choose Car2Fix?</h2>
                <p class="text-gray-500 max-w-2xl mx-auto">Our integrated platform makes car ownership stress-free. From booking to billing, we handle it all.</p>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-3 gap-8">
                <div class="bg-gray-50 p-8 rounded-2xl hover:shadow-xl transition border border-gray-100 group">
                    <div class="w-14 h-14 bg-blue-100 rounded-lg flex items-center justify-center mb-6 group-hover:bg-brand-light transition">
                        <i class="fa-regular fa-calendar-check text-2xl text-brand-light group-hover:text-white transition"></i>
                    </div>
                    <h3 class="text-xl font-bold text-gray-900 mb-3">Easy Online Booking</h3>
                    <p class="text-gray-600">Schedule your service in seconds. Choose your preferred date, time, and service type without making a call.</p>
                </div>

                <div class="bg-gray-50 p-8 rounded-2xl hover:shadow-xl transition border border-gray-100 group">
                    <div class="w-14 h-14 bg-purple-100 rounded-lg flex items-center justify-center mb-6 group-hover:bg-purple-500 transition">
                        <i class="fa-solid fa-clock-rotate-left text-2xl text-purple-500 group-hover:text-white transition"></i>
                    </div>
                    <h3 class="text-xl font-bold text-gray-900 mb-3">Digital Service Log</h3>
                    <p class="text-gray-600">Never lose a receipt again. View your vehicle's full repair history and parts list anytime, anywhere.</p>
                </div>

                <div class="bg-gray-50 p-8 rounded-2xl hover:shadow-xl transition border border-gray-100 group">
                    <div class="w-14 h-14 bg-green-100 rounded-lg flex items-center justify-center mb-6 group-hover:bg-green-500 transition">
                        <i class="fa-solid fa-box-open text-2xl text-green-500 group-hover:text-white transition"></i>
                    </div>
                    <h3 class="text-xl font-bold text-gray-900 mb-3">Genuine Parts Tracking</h3>
                    <p class="text-gray-600">We use real-time inventory tracking to ensure the right parts are available for your repair instantly.</p>
                </div>

                <div class="bg-gray-50 p-8 rounded-2xl hover:shadow-xl transition border border-gray-100 group md:col-span-1 md:col-start-1 lg:col-span-1 lg:col-start-2">
                    <div class="w-14 h-14 bg-orange-100 rounded-lg flex items-center justify-center mb-6 group-hover:bg-orange-500 transition">
                        <i class="fa-solid fa-file-invoice-dollar text-2xl text-orange-500 group-hover:text-white transition"></i>
                    </div>
                    <h3 class="text-xl font-bold text-gray-900 mb-3">Transparent Billing</h3>
                    <p class="text-gray-600">No hidden fees. Receive automated, itemized invoices directly to your dashboard when service is complete.</p>
                </div>

                <div class="bg-gray-50 p-8 rounded-2xl hover:shadow-xl transition border border-gray-100 group md:col-span-1">
                    <div class="w-14 h-14 bg-slate-200 rounded-lg flex items-center justify-center mb-6 group-hover:bg-slate-700 transition">
                        <i class="fa-solid fa-chart-line text-2xl text-slate-700 group-hover:text-white transition"></i>
                    </div>
                    <h3 class="text-xl font-bold text-gray-900 mb-3">Data-Driven Quality</h3>
                    <p class="text-gray-600">Our workshop uses better reporting and booking visibility to maintain high efficiency and reliable service standards.</p>
                </div>
            </div>
        </div>
    </section>

    <footer id="contact" class="bg-brand-blue text-gray-300 py-12">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div class="flex flex-col md:flex-row justify-between items-center">
                <div class="mb-6 md:mb-0">
                    <span class="text-2xl font-bold text-white"><i class="fa-solid fa-wrench text-brand-light mr-2"></i>Car2Fix</span>
                    <p class="text-sm mt-2 text-gray-400">Your trusted partner in vehicle maintenance.</p>
                </div>
                <div class="flex space-x-6 text-sm">
                    <a href="${pageContext.request.contextPath}/customer/login.jsp" class="hover:text-white transition">Customer Portal</a>
                    <a href="${pageContext.request.contextPath}/staff/login.jsp" class="hover:text-white transition">Staff Portal</a>
                    <a href="${pageContext.request.contextPath}/customer/register.jsp" class="hover:text-white transition">Register</a>
                </div>
            </div>
            <div class="border-t border-gray-700 mt-8 pt-8 flex flex-col md:flex-row justify-between items-center text-xs">
                <p>&copy; 2026 Car2Fix. All rights reserved.</p>
                <div class="mt-4 md:mt-0">
                    <a href="${pageContext.request.contextPath}/staff/login.jsp" class="text-gray-500 hover:text-white transition flex items-center gap-1">
                        <i class="fa-solid fa-lock"></i> Staff / Admin Portal
                    </a>
                </div>
            </div>
        </div>
    </footer>
</body>
</html>
