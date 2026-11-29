using DMS.GenAI.Consumers;
using MassTransit;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace DMS.GenAI;

public class Program
{
    public static void Main(string[] args)
    {
        var builder = Host.CreateApplicationBuilder(args);

        builder.Configuration
            .AddJsonFile("appsettings.json", optional: true, reloadOnChange: true)
            .AddEnvironmentVariables();

        // Configure Logging
        builder.Logging.ClearProviders();
        builder.Logging.AddConsole();

        // Configure GenAI (Google Gemini)
        builder.Services.AddGenAi(builder.Configuration);

        // Configure MassTransit with RabbitMQ
        builder.Services.AddMassTransit(x =>
        {
            x.AddConsumer<GenAiWorkerConsumer>();

            x.UsingRabbitMq((context, cfg) =>
            {
                var connectionString = builder.Configuration.GetConnectionString("RabbitMq")
                                       ?? throw new InvalidOperationException("RabbitMQ connection string is missing.");
                cfg.Host(connectionString);

                cfg.ReceiveEndpoint("genai-process-queue", e =>
                {
                    // Keep parallel Gemini requests low to stay within the API rate limits
                    e.ConcurrentMessageLimit = 2;
                    e.ConfigureConsumer<GenAiWorkerConsumer>(context);
                });
            });
        });

        var host = builder.Build();
        host.Run();
    }
}
