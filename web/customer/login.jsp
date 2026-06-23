<%-- 
    Document   : customer
    Created on : 20 Jan 2026, 2:32:44 PM
    Author     : Danish
--%>

<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Car2Fix - Sign In</title>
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
        <div class="absolute inset-0 bg-[url('https://images.unsplash.com/photo-1487754180451-c456f719a1fc?q=80&w=2000&auto=format&fit=crop')] bg-cover bg-center opacity-40"></div>

        <div class="relative z-10 text-white p-12 max-w-lg">
            <div class="flex items-center gap-3 mb-8">
                <i class="fa-solid fa-wrench text-brand-accent text-3xl"></i>
                <span class="text-4xl font-bold tracking-tight">Car2Fix</span>
            </div>
            <h2 class="text-3xl font-bold mb-4">Your Car's Best Friend.</h2>
            <p class="text-gray-300 text-lg leading-relaxed">
                Join thousands of car owners who manage their maintenance, track repairs, and view invoices online with complete transparency.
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
                <h2 class="text-3xl font-bold text-gray-900">Welcome back</h2>
                <p class="mt-2 text-gray-600">Please enter your details to sign in.</p>
            </div>

            <% if (request.getAttribute("error") != null) { %>
            <div class="rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700 text-center">
                <%= request.getAttribute("error") %>
            </div>
            <% } %>

            <% if (request.getAttribute("success") != null) { %>
            <div class="rounded-lg border border-green-200 bg-green-50 px-4 py-3 text-sm text-green-700 text-center">
                <%= request.getAttribute("success") %>
            </div>
            <% } %>

            <form action="${pageContext.request.contextPath}/auth" method="post" class="mt-8 space-y-6 block">
                <input type="hidden" name="action" value="login">
                <input type="hidden" name="userType" value="customer">

                <div class="space-y-4">
                    <div>
                        <label for="username" class="block text-sm font-medium text-gray-700">Username</label>
                        <input id="username" name="username" type="text" required class="mt-1 block w-full px-3 py-2.5 border border-gray-300 rounded-lg shadow-sm focus:outline-none focus:ring-brand-light focus:border-brand-light sm:text-sm" placeholder="Enter your username">
                    </div>
                    <div>
                        <label for="password" class="block text-sm font-medium text-gray-700">Password</label>
                        <div class="mt-1 relative rounded-md shadow-sm">
                            <input id="password" name="password" type="password" required class="block w-full px-3 py-2.5 pr-12 border border-gray-300 rounded-lg shadow-sm focus:outline-none focus:ring-brand-light focus:border-brand-light sm:text-sm" placeholder="Enter your password">
                            <button type="button" id="togglePassword" class="absolute inset-y-0 right-0 pr-3 flex items-center text-gray-400 hover:text-brand-light" aria-label="Show password">
                                <i class="fa-regular fa-eye" id="eyeOpen"></i>
                                <i class="fa-regular fa-eye-slash hidden" id="eyeClosed"></i>
                            </button>
                        </div>
                    </div>
                </div>

                <div class="flex items-center justify-between">
                    <div class="flex items-center">
                        <input id="remember-me" name="remember-me" type="checkbox" class="h-4 w-4 text-brand-accent focus:ring-brand-accent border-gray-300 rounded">
                        <label for="remember-me" class="ml-2 block text-sm text-gray-900">Remember me</label>
                    </div>
                    <div class="text-sm">
                        <a href="${pageContext.request.contextPath}/customer/register.jsp" class="font-medium text-brand-light hover:text-blue-500">Need an account?</a>
                    </div>
                </div>

                <button type="submit" class="w-full flex justify-center py-3 px-4 border border-transparent rounded-lg shadow-sm text-sm font-bold text-white bg-brand-blue hover:bg-slate-800 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-brand-blue transition">
                    Sign in
                </button>

                <div class="relative mt-6">
                    <div class="absolute inset-0 flex items-center">
                        <div class="w-full border-t border-gray-300"></div>
                    </div>
                    <div class="relative flex justify-center text-sm">
                        <span class="px-2 bg-white text-gray-500">New to Car2Fix?</span>
                    </div>
                </div>

                <div class="text-center">
                    <a href="${pageContext.request.contextPath}/customer/register.jsp" class="text-brand-accent font-semibold hover:text-orange-600">Create an account</a>
                </div>
            </form>

            <div class="mt-12 text-center border-t border-gray-100 pt-6">
                <a href="${pageContext.request.contextPath}/staff/login.jsp" class="text-xs text-gray-400 hover:text-gray-600"><i class="fa-solid fa-lock mr-1"></i> Staff / Admin Portal Login</a>
            </div>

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
