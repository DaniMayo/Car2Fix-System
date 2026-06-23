<%-- 
    Document   : register
    Created on : 20 Jan 2026, 2:33:06 PM
    Author     : Danish
--%>

<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Car2Fix - Create Account</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap" rel="stylesheet">
    <script>
        tailwind.config = {
            theme: {
                extend: {
                    fontFamily: { sans: ['Inter', 'sans-serif'] },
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
<body class="bg-gray-50 min-h-screen flex overflow-hidden font-sans">
    <div class="hidden lg:flex w-1/2 bg-brand-blue relative items-center justify-center overflow-hidden">
        <div class="absolute inset-0 bg-[url('https://images.unsplash.com/photo-1486262715619-67b85e0b08d3?q=80&w=2000&auto=format&fit=crop')] bg-cover bg-center opacity-35"></div>

        <div class="relative z-10 text-white p-12 max-w-lg">
            <div class="flex items-center gap-3 mb-8">
                <i class="fa-solid fa-wrench text-brand-accent text-3xl"></i>
                <span class="text-4xl font-bold tracking-tight">Car2Fix</span>
            </div>
            <h2 class="text-3xl font-bold mb-4">Create your workshop account.</h2>
            <p class="text-gray-300 text-lg leading-relaxed">
                Register once to manage bookings, track service progress, store vehicle details, and keep your maintenance history organized in one place.
            </p>
        </div>
    </div>

    <div class="w-full lg:w-1/2 flex flex-col justify-center items-center p-8 bg-white overflow-y-auto">
        <div class="w-full max-w-md space-y-8">
            <div class="lg:hidden text-center mb-8">
                <a href="${pageContext.request.contextPath}/index.jsp" class="inline-flex items-center gap-2 text-brand-blue">
                    <i class="fa-solid fa-wrench text-brand-accent text-2xl"></i>
                    <span class="font-bold text-2xl">Car2Fix</span>
                </a>
            </div>

            <div class="text-center">
                <h2 class="text-3xl font-bold text-gray-900">Create Account</h2>
                <p class="mt-2 text-gray-600">Start managing your vehicle service experience today.</p>
            </div>

            <% if (request.getAttribute("error") != null) { %>
            <div class="rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700 text-center">
                <%= request.getAttribute("error") %>
            </div>
            <% } %>

            <form action="${pageContext.request.contextPath}/auth" method="post" class="mt-8 space-y-5">
                <input type="hidden" name="action" value="register">

                <div class="space-y-4">
                    <div>
                        <label for="fullName" class="block text-sm font-medium text-gray-700">Full Name</label>
                        <input type="text" id="fullName" name="fullName" required class="mt-1 block w-full px-3 py-2.5 border border-gray-300 rounded-lg shadow-sm focus:outline-none focus:ring-brand-light focus:border-brand-light sm:text-sm" placeholder="John Doe">
                    </div>

                    <div>
                        <label for="username" class="block text-sm font-medium text-gray-700">Username</label>
                        <input type="text" id="username" name="username" required class="mt-1 block w-full px-3 py-2.5 border border-gray-300 rounded-lg shadow-sm focus:outline-none focus:ring-brand-light focus:border-brand-light sm:text-sm" placeholder="Choose a username">
                    </div>

                    <div>
                        <label for="password" class="block text-sm font-medium text-gray-700">Password</label>
                        <div class="mt-1 relative rounded-md shadow-sm">
                            <input type="password" id="password" name="password" required class="block w-full px-3 py-2.5 pr-12 border border-gray-300 rounded-lg shadow-sm focus:outline-none focus:ring-brand-light focus:border-brand-light sm:text-sm" placeholder="Create a password">
                            <button type="button" id="togglePassword" class="absolute inset-y-0 right-0 pr-3 flex items-center text-gray-400 hover:text-brand-light" aria-label="Show password">
                                <i class="fa-regular fa-eye" id="eyeOpen"></i>
                                <i class="fa-regular fa-eye-slash hidden" id="eyeClosed"></i>
                            </button>
                        </div>
                    </div>

                    <div>
                        <label for="phoneNumber" class="block text-sm font-medium text-gray-700">Phone Number</label>
                        <input type="tel" id="phoneNumber" name="phoneNumber" required class="mt-1 block w-full px-3 py-2.5 border border-gray-300 rounded-lg shadow-sm focus:outline-none focus:ring-brand-light focus:border-brand-light sm:text-sm" placeholder="+60 12-345 6789">
                    </div>

                    <div>
                        <label for="address" class="block text-sm font-medium text-gray-700">Address</label>
                        <textarea id="address" name="address" rows="3" required class="mt-1 block w-full px-3 py-2.5 border border-gray-300 rounded-lg shadow-sm focus:outline-none focus:ring-brand-light focus:border-brand-light sm:text-sm resize-none" placeholder="Enter your address"></textarea>
                    </div>
                </div>

                <button type="submit" class="w-full flex justify-center py-3 px-4 border border-transparent rounded-lg shadow-sm text-sm font-bold text-white bg-brand-accent hover:bg-orange-600 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-brand-accent transition">
                    Create Account
                </button>

                <div class="text-center mt-6">
                    <span class="text-gray-600 text-sm">Already have an account?</span>
                    <a href="${pageContext.request.contextPath}/customer/login.jsp" class="text-brand-light font-semibold hover:text-blue-600 ml-1 text-sm">Sign in</a>
                </div>
            </form>

            <div class="text-center">
                <a href="${pageContext.request.contextPath}/index.jsp" class="text-sm text-gray-500 hover:text-gray-700 inline-flex items-center gap-2">
                    <i class="fa-solid fa-arrow-left"></i> Back to Home
                </a>
            </div>
        </div>
    </div>

    <script>
        (function () {
            const button = document.getElementById('togglePassword');
            const input = document.getElementById('password');
            const eyeOpen = document.getElementById('eyeOpen');
            const eyeClosed = document.getElementById('eyeClosed');

            if (!button || !input) {
                return;
            }

            button.addEventListener('click', function () {
                const visible = input.type === 'text';
                input.type = visible ? 'password' : 'text';
                eyeOpen.classList.toggle('hidden', !visible);
                eyeClosed.classList.toggle('hidden', visible);
                button.setAttribute('aria-label', visible ? 'Show password' : 'Hide password');
            });
        })();
    </script>
</body>
</html>
