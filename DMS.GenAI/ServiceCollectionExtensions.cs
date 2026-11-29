using DMS.GenAI.Options;
using DMS.GenAI.Services;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;

namespace DMS.GenAI;

public static class ServiceCollectionExtensions
{
    public static IServiceCollection AddGenAi(this IServiceCollection services, IConfiguration configuration)
    {
        services.Configure<GeminiOptions>(configuration.GetSection(GeminiOptions.SectionName));

        services.AddHttpClient<ISummaryService, GeminiSummaryService>((sp, client) =>
        {
            var options = sp.GetRequiredService<IOptions<GeminiOptions>>().Value;
            var baseUrl = options.BaseUrl.EndsWith('/') ? options.BaseUrl : options.BaseUrl + "/";
            client.BaseAddress = new Uri(baseUrl);
            // The per-attempt timeout is enforced in GeminiSummaryService (Gemini__TimeoutSeconds).
            client.Timeout = Timeout.InfiniteTimeSpan;
        });

        return services;
    }
}
