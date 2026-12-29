import QtQuick

/** Finds the Home Assistant that a person means by an address, such as one without http. */
Helper {
	id: check

	enum Problem { None, NoServer, UntrustedCertificate, NoLogin, NoPython }

	signal found(string address)
	signal notFound(int problem)

	script: "find_servers.py"
	onAnswered: answer => {
		if (answer.addresses.length > 0)
			found(answer.addresses[0])
		else
			notFound(answer.hasUntrustedCertificate ? AddressCheck.Problem.UntrustedCertificate : AddressCheck.Problem.NoServer)
	}
	onFailed: isPythonMissing => notFound(isPythonMissing ? AddressCheck.Problem.NoPython : AddressCheck.Problem.NoServer)
}
