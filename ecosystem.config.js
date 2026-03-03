module.exports = {
  apps: [
    {
      name: 'econsim-api',
      script: '/home/zack/.julia/juliaup/julia-1.12.4+0.x64.linux.gnu/bin/julia',
      args: '--project=. src/econsim_server.jl',
      cwd: '/home/zack/repos/beforeit-sim',
      env: {
        ECONSIM_PORT: 8181,
        ECONSIM_HOST: '0.0.0.0',
      },
      instances: 1,
      autorestart: true,
      watch: false,
      max_memory_restart: '1G',
      error_file: '/home/zack/repos/beforeit-sim/logs/econsim-api-error.log',
      out_file: '/home/zack/repos/beforeit-sim/logs/econsim-api-out.log',
    },
    {
      name: 'econsim-dashboard',
      script: 'node_modules/.bin/next',
      args: 'start -p 3876',
      cwd: '/home/zack/repos/beforeit-sim/dashboard',
      env: {
        NODE_ENV: 'production',
        // Use empty string to make API calls relative (go through nginx proxy)
        NEXT_PUBLIC_ECONSIM_API_URL: '',
      },
      instances: 1,
      exec_mode: 'fork',
      autorestart: true,
      watch: false,
      max_memory_restart: '500M',
      error_file: '/home/zack/repos/beforeit-sim/logs/econsim-dashboard-error.log',
      out_file: '/home/zack/repos/beforeit-sim/logs/econsim-dashboard-out.log',
    },
  ],
};
