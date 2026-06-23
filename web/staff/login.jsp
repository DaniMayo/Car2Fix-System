<%-- 
    Document   : login
    Created on : 20 Jan 2026, 2:33:59 PM
    Author     : Danish
--%>

<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Car2Fix - Staff & Mechanic Portal</title>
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
                            light: '#3B82F6'
                        }
                    }
                }
            }
        };
    </script>
</head>
<body class="bg-slate-900 min-h-screen flex flex-col justify-center items-center relative overflow-hidden font-sans">
    <div class="absolute inset-0 z-0 opacity-10"
         style="background-image: radial-gradient(#ffffff 1px, transparent 1px); background-size: 30px 30px;">
    </div>

    <div class="relative z-10 w-full max-w-md bg-white rounded-xl shadow-2xl overflow-hidden border border-gray-700">
        <div class="bg-gray-100 px-8 py-4 border-b border-gray-200 flex justify-between items-center">
            <div class="flex items-center gap-2 text-brand-blue">
                <i class="fa-solid fa-wrench"></i>
                <span class="font-bold text-lg tracking-tight">Car2Fix</span>
            </div>
            <div class="flex items-center gap-1.5 px-2 py-1 bg-amber-100 text-amber-800 rounded text-xs font-semibold border border-amber-200">
                <i class="fa-solid fa-shield-halved"></i> ADMIN & STAFF
            </div>
        </div>

        <div class="p-8">
            <div class="mb-6">
                <a href="${pageContext.request.contextPath}/index.jsp" class="inline-flex items-center gap-2 rounded-lg border border-gray-200 bg-gray-50 px-4 py-2 text-sm font-medium text-gray-600 transition hover:border-gray-300 hover:bg-white hover:text-brand-blue">
                    <i class="fa-solid fa-arrow-left"></i>
                    Back to Home
                </a>
            </div>

            <div class="text-center mb-8">
                <h2 class="text-2xl font-bold text-gray-900">Workshop Portal Access</h2>
                
            </div>

            <% if (request.getAttribute("error") != null) { %>
            <div class="mb-6 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700 text-center">
                <%= request.getAttribute("error") %>
            </div>
            <% } %>

            <form action="${pageContext.request.contextPath}/auth" method="post" class="space-y-6">
                <input type="hidden" name="action" value="login">
                <input type="hidden" name="userType" value="staff">

                <div>
                    <label for="username" class="block text-sm font-medium text-gray-700">Username</label>
                    <div class="mt-1 relative rounded-md shadow-sm">
                        <div class="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
                            <i class="fa-solid fa-user-tag text-gray-400"></i>
                        </div>
                        <input type="text" name="username" id="username" required class="focus:ring-brand-light focus:border-brand-light block w-full pl-10 sm:text-sm border-gray-300 rounded-lg py-2.5 border" placeholder="Enter username">
                    </div>
                </div>

                <div>
                    <label for="password" class="block text-sm font-medium text-gray-700">Password</label>
                    <div class="mt-1 relative rounded-md shadow-sm">
                        <div class="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
                            <i class="fa-solid fa-lock text-gray-400"></i>
                        </div>
                        <input type="password" name="password" id="password" required class="focus:ring-brand-light focus:border-brand-light block w-full pl-10 pr-12 sm:text-sm border-gray-300 rounded-lg py-2.5 border" placeholder="Enter password">
                        <button type="button" id="togglePassword" class="absolute inset-y-0 right-0 pr-3 flex items-center text-gray-400 hover:text-brand-light" aria-label="Show password">
                            <i class="fa-regular fa-eye" id="eyeOpen"></i>
                            <i class="fa-regular fa-eye-slash hidden" id="eyeClosed"></i>
                        </button>
                    </div>
                </div>

                <div class="flex items-center justify-between">
                    <div class="flex items-center">
                        <input id="remember-device" name="remember-device" type="checkbox" class="h-4 w-4 text-brand-light focus:ring-brand-light border-gray-300 rounded">
                        <label for="remember-device" class="ml-2 block text-sm text-gray-600">Trust this device</label>
                    </div>
                </div>

                <button type="submit" class="w-full flex justify-center py-3 px-4 border border-transparent rounded-lg shadow-sm text-sm font-bold text-white bg-brand-blue hover:bg-slate-800 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-slate-900 transition items-center gap-2">
                    <i class="fa-solid fa-right-to-bracket"></i> Authenticate
                </button>
            </form>

            <div class="mt-6 text-center">
                <span class="text-sm text-gray-400">Lost your credentials? Contact IT Support.</span>
            </div>
        </div>

        <div class="bg-gray-50 border-t border-gray-200 px-8 py-3 flex justify-between items-center text-xs text-gray-400">
            <span>Workshop Portal</span>
            <div class="flex items-center gap-1.5">
                <span class="w-2 h-2 bg-green-500 rounded-full animate-pulse"></span>
                System Online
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
