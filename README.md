# EasyDevRun

An interactive Windows PowerShell setup script for configuring a local development workspace. It collects Jira connection details and the directory where you keep Git repositories.

## Before running

Read [setup.ps1](setup.ps1) and [config.ps1](config.ps1) first. The setup script writes local configuration and uses Windows Credential Manager through `cmdkey`. Review the credential handling before using a real account. Use dummy data when exploring the prompts.

## Start setup

Open PowerShell in the repository directory and run the following command.

```powershell
.\setup.ps1
```

Follow the prompts for your Jira domain, email, API token and repositories directory. Check the configuration summary before saving. Keep local settings and credentials out of version control.

[helpers.ps1](helpers.ps1) contains the credential lookup helper.
