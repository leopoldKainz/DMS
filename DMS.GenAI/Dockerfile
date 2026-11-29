# Build stage
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build

WORKDIR /src

# Copy project files
COPY DMS.GenAI/DMS.GenAI.csproj DMS.GenAI/
COPY DMS.Business.Models/DMS.Business.Models.csproj DMS.Business.Models/
COPY DMS.DAL/DMS.DAL.csproj DMS.DAL/

# Restore dependencies
RUN dotnet restore DMS.GenAI/DMS.GenAI.csproj

# Copy source code
COPY DMS.GenAI/ DMS.GenAI/
COPY DMS.Business.Models/ DMS.Business.Models/
COPY DMS.DAL/ DMS.DAL/

# Build and publish
RUN dotnet publish DMS.GenAI/DMS.GenAI.csproj \
    -c Release \
    -o /app/publish \
    --no-restore

# Runtime stage
FROM mcr.microsoft.com/dotnet/runtime:10.0 AS final

WORKDIR /app

COPY --from=build /app/publish .

ENTRYPOINT ["dotnet", "DMS.GenAI.dll"]
